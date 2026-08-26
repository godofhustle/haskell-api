{-# LANGUAGE DeriveGeneric #-}

module Lib
    ( Book(..)
    , BookId
    , Library
    , LibraryError(..)
    , emptyLibrary
    , addBook
    , getBook
    , listBooks
    , updateBook
    , removeBook
    ) where

import Data.Aeson (ToJSON, FromJSON)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import GHC.Generics (Generic)

type BookId = Int

data Book = Book
    { bookId        :: BookId
    , bookTitle     :: Text
    , bookAuthor    :: Text
    , bookYear      :: Int
    , bookAvailable :: Bool
    } deriving (Eq, Show, Generic)

instance ToJSON Book
instance FromJSON Book

data Library = Library
    { libNextId :: BookId
    , libBooks  :: Map BookId Book
    } deriving (Eq, Show)

data LibraryError
    = BookNotFound BookId
    | InvalidBook Text
    deriving (Eq, Show)

emptyLibrary :: Library
emptyLibrary = Library 1 Map.empty

addBook :: Text -> Text -> Int -> Library -> Either LibraryError (Book, Library)
addBook title author year lib
    | title == ""  = Left (InvalidBook "title must not be empty")
    | author == "" = Left (InvalidBook "author must not be empty")
    | year <= 0    = Left (InvalidBook "year must be positive")
    | otherwise =
        let i   = libNextId lib
            book = Book i title author year True
            lib' = lib { libNextId = i + 1
                       , libBooks  = Map.insert i book (libBooks lib) }
        in Right (book, lib')

getBook :: BookId -> Library -> Either LibraryError Book
getBook i lib = maybe (Left (BookNotFound i)) Right (Map.lookup i (libBooks lib))

listBooks :: Library -> [Book]
listBooks = Map.elems . libBooks

updateBook
    :: BookId -> Text -> Text -> Int -> Bool -> Library
    -> Either LibraryError Library
updateBook i title author year avail lib = case getBook i lib of
    Left err -> Left err
    Right _  ->
        let book = Book i title author year avail
        in Right lib { libBooks = Map.insert i book (libBooks lib) }

removeBook :: BookId -> Library -> Either LibraryError Library
removeBook i lib = case getBook i lib of
    Left err -> Left err
    Right _  -> Right lib { libBooks = Map.delete i (libBooks lib) }
