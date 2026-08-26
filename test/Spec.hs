module Main (main) where

import Lib
    ( Book(..), LibraryError(..)
    , addBook, emptyLibrary, getBook, listBooks, removeBook, updateBook
    )
import Test.Hspec

main :: IO ()
main = hspec $ do
    describe "addBook" $ do
        it "creates a book and assigns the next id" $ do
            let (book, lib) = either (error "unexpected") id
                    (addBook "1984" "Orwell" 1949 emptyLibrary)
            bookId book `shouldBe` 1
            bookTitle book `shouldBe` "1984"
            bookAvailable book `shouldBe` True
            length (listBooks lib) `shouldBe` 1

        it "rejects an empty title" $ do
            addBook "" "Orwell" 1949 emptyLibrary
                `shouldBe` Left (InvalidBook "title must not be empty")

        it "rejects a non-positive year" $ do
            addBook "1984" "Orwell" 0 emptyLibrary
                `shouldBe` Left (InvalidBook "year must be positive")

    describe "getBook" $ do
        it "returns BookNotFound for unknown id" $ do
            getBook 42 emptyLibrary `shouldBe` Left (BookNotFound 42)

        it "finds an added book" $ do
            let (book, lib) = either (error "unexpected") id
                    (addBook "Dune" "Herbert" 1965 emptyLibrary)
            getBook (bookId book) lib `shouldBe` Right book

    describe "updateBook" $ do
        it "updates fields of an existing book" $ do
            let (book, lib0) = either (error "unexpected") id
                    (addBook "Dune" "Herbert" 1965 emptyLibrary)
                lib1 = either (error "unexpected") id
                    (updateBook (bookId book) "Dune" "Frank Herbert" 1965 False lib0)
            let Right updated = getBook (bookId book) lib1
            bookAuthor updated `shouldBe` "Frank Herbert"
            bookAvailable updated `shouldBe` False

        it "fails to update a missing book" $ do
            updateBook 7 "x" "y" 2000 True emptyLibrary
                `shouldBe` Left (BookNotFound 7)

    describe "removeBook" $ do
        it "removes an existing book" $ do
            let (book, lib0) = either (error "unexpected") id
                    (addBook "Dune" "Herbert" 1965 emptyLibrary)
                lib1 = either (error "unexpected") id (removeBook (bookId book) lib0)
            listBooks lib1 `shouldBe` []
            getBook (bookId book) lib1 `shouldBe` Left (BookNotFound (bookId book))
