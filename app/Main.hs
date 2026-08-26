{-# LANGUAGE OverloadedStrings #-}

module Main (main) where

import Control.Concurrent.STM (TVar, atomically, newTVarIO, readTVar, writeTVar)
import Control.Monad.IO.Class (liftIO)
import Data.Aeson (eitherDecode)
import Data.Text (Text)
import Network.HTTP.Types (status200, status201, status400, status404)
import Web.Scotty

import Lib
    ( Book, Library, LibraryError(..)
    , addBook, emptyLibrary, getBook, listBooks, removeBook, updateBook
    )

data NewBook = NewBook
    { nbTitle  :: Text
    , nbAuthor :: Text
    , nbYear   :: Int
    } deriving (Show)

instance Data.Aeson.FromJSON NewBook where
    parseJSON = Data.Aeson.withObject "NewBook" $ \o -> NewBook
        <$> o Data.Aeson..: "title"
        <*> o Data.Aeson..: "author"
        <*> o Data.Aeson..: "year"

data UpdateBook = UpdateBook
    { ubTitle     :: Text
    , ubAuthor    :: Text
    , ubYear      :: Int
    , ubAvailable :: Bool
    } deriving (Show)

instance Data.Aeson.FromJSON UpdateBook where
    parseJSON = Data.Aeson.withObject "UpdateBook" $ \o -> UpdateBook
        <$> o Data.Aeson..: "title"
        <*> o Data.Aeson..: "author"
        <*> o Data.Aeson..: "year"
        <*> o Data.Aeson..: "available"

errorBody :: LibraryError -> (Int, Text)
errorBody (BookNotFound i) = (404, "Book not found: " <> showT i)
errorBody (InvalidBook m)  = (400, m)

showT :: Show a => a -> Text
showT = Data.Text.pack . show

main :: IO ()
main = do
    store <- newTVarIO emptyLibrary
    putStrLn "Library API running on http://localhost:3000"
    scotty 3000 $ do

        get "/books" $ do
            books <- liftIO $ atomically (readTVar store)
            json (listBooks books)

        get "/books/:id" $ do
            i <- param "id"
            result <- liftIO $ runState store (\lib -> (\b -> (b, lib)) <$> getBook i lib)
            case result of
                Left err  -> errResponse err
                Right book -> json book

        post "/books" $ do
            body <- decodeBody
            case body of
                Left msg -> do
                    status status400
                    text msg
                Right nb -> do
                    result <- liftIO $ runState store
                        (addBook (nbTitle nb) (nbAuthor nb) (nbYear nb))
                    case result of
                        Left err -> errResponse err
                        Right book -> do
                            status status201
                            json book

        put "/books/:id" $ do
            i <- param "id"
            body <- decodeBody
            case body of
                Left msg -> do
                    status status400
                    text msg
                Right ub -> do
                    result <- liftIO $ runState store
                        (updateBook i (ubTitle ub) (ubAuthor ub) (ubYear ub) (ubAvailable ub))
                    case result of
                        Left err -> errResponse err
                        Right _  -> do
                            status status200
                            text "updated"

        delete "/books/:id" $ do
            i <- param "id"
            result <- liftIO $ runState store (removeBook i)
            case result of
                Left err -> errResponse err
                Right _  -> do
                    status status200
                    text "deleted"

-- | Decode the request body as JSON of any FromJSON type, reporting decode errors.
decodeBody :: Data.Aeson.FromJSON a => ActionM (Either Text a)
decodeBody = do
    b <- body
    case eitherDecode b of
        Right v -> pure (Right v)
        Left msg -> pure (Left (Data.Text.pack msg))

errResponse :: LibraryError -> ActionM ()
errResponse err = do
    let (code, msg) = errorBody err
    status (toStatus code)
    text msg

toStatus :: Int -> Network.HTTP.Types.Status
toStatus 400 = status400
toStatus 404 = status404
toStatus _   = status404

-- | Atomically run a pure state transition and persist the new state.
runState
    :: TVar Library
    -> (Library -> Either LibraryError (a, Library))
    -> IO (Either LibraryError a)
runState v f = atomically $ do
    s <- readTVar v
    case f s of
        Left err    -> pure (Left err)
        Right (a, s') -> do
            writeTVar v s'
            pure (Right a)
