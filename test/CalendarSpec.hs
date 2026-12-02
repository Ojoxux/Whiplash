{-# LANGUAGE OverloadedStrings #-}

module Main (main) where

import Calendar
  ( CalendarConfig (..)
  , DayEntry (..)
  , emptyCalendarConfig
  , isDayOff
  , loadCalendar
  , readDay
  , todayMessage
  )
import Control.Exception (bracket, finally)
import Data.Text (Text, isInfixOf, pack)
import qualified Data.Text.IO as TIO
import Data.Time (Day)
import GHC.IO.Handle (hDuplicate, hDuplicateTo)
import Network.Socket
  ( Family (AF_INET)
  , SockAddr (SockAddrInet)
  , SocketType (Stream)
  , bind
  , close
  , defaultProtocol
  , socket
  , socketPort
  , tupleToHostAddress
  , withSocketsDo
  )
import System.Directory (getTemporaryDirectory, removeFile)
import System.Environment (lookupEnv, setEnv, unsetEnv)
import System.Exit (exitFailure)
import System.IO (SeekMode (AbsoluteSeek), hClose, hFlush, hSeek, openTempFile, stdout)

main :: IO ()
main = do
  apiFailures <- calendarApiFailures
  let allFailures = failures ++ apiFailures
  if null allFailures
    then pure ()
    else do
      mapM_ print allFailures
      exitFailure
  where
    failures = concat
      [ [ "2026-07-06 should be off" | not (isDayOff day20260706 cfg) ]
      , [ "2026-07-07 should be school" | isDayOff day20260707 cfg ]
      , [ "2026-07-12 should be off (Sunday)" | not (isDayOff day20260712 cfg) ]
      , [ "2026-07-20 should be off (Marine Day)" | not (isDayOff day20260720 cfg) ]
      , [ "2026-07-21 should be school" | isDayOff day20260721 cfg ]
      , [ "2026-07-27 should be off" | not (isDayOff day20260727 cfg) ]
      , [ "2026-08-03 should be off" | not (isDayOff day20260803 cfg) ]
      , [ "2026-08-04 should be school (no makeup exam days)" | isDayOff day20260804 cfg ]
      , [ "message for school day" | todayMessage day20260707 cfg /= "今日は学校っす" ]
      , [ "message for holiday" | todayMessage day20260706 cfg /= "今日は休みっす" ]
      , [ "readDay parses YYYY-MM-DD" | readDay "2026-07-06" /= Just day20260706 ]
      , [ "empty config: Sunday should be off" | not (isDayOff day20260712 emptyCalendarConfig) ]
      , [ "empty config: weekday without holiday should be school" | isDayOff day20260707 emptyCalendarConfig ]
      ]

calendarApiFailures :: IO [String]
calendarApiFailures = withSocketsDo $
  bracket (socket AF_INET Stream defaultProtocol) close $ \endpoint -> do
    -- A bound socket that is not listening gives a deterministic connection failure.
    bind endpoint $ SockAddrInet 0 (tupleToHostAddress (127, 0, 0, 1))
    port <- socketPort endpoint
    let clientId = "calendar-test-client-id"
        clientSecret = "calendar-test-client-secret"
        env =
          [ ("CALENDAR_API_URL", "http://127.0.0.1:" ++ show port ++ "/api/calendar")
          , ("CF_ACCESS_CLIENT_ID", clientId)
          , ("CF_ACCESS_CLIENT_SECRET", clientSecret)
          , ("no_proxy", "127.0.0.1")
          , ("NO_PROXY", "127.0.0.1")
          ]
    (result, output) <- foldr withEnv (captureCalendarLog loadCalendar) env
    pure $
      [ "API connection failure should fall back to the empty calendar" | result /= emptyCalendarConfig ]
        ++ [ "API connection failure should emit a warning" | not ("warning: failed to fetch calendar:" `isInfixOf` output) ]
        ++ [ "API warning should omit the Access client ID and secret" | any (\value -> pack value `isInfixOf` output) [clientId, clientSecret] ]

withEnv :: (String, String) -> IO a -> IO a
withEnv (key, value) action =
  bracket (lookupEnv key) (maybe (unsetEnv key) (setEnv key)) $ \_ -> do
    setEnv key value
    action

captureCalendarLog :: IO a -> IO (a, Text)
captureCalendarLog action = do
  tempDir <- getTemporaryDirectory
  bracket (openTempFile tempDir "yasumi-calendar-test") (\(path, handle) -> hClose handle `finally` removeFile path) $
    \(_, handle) ->
      bracket (hDuplicate stdout) hClose $ \saved -> do
        result <- (hDuplicateTo handle stdout >> action) `finally` (hFlush stdout `finally` hDuplicateTo saved stdout)
        hSeek handle AbsoluteSeek 0
        output <- TIO.hGetContents handle
        pure (result, output)

cfg :: CalendarConfig
cfg =
  CalendarConfig
    { closedDates =
        [ DayEntry day20260706 "休み"
        , DayEntry day20260727 "休み"
        , DayEntry day20260803 "休み"
        ]
    , openDates = []
    }

day20260706, day20260707, day20260712, day20260720, day20260721, day20260727, day20260803, day20260804 :: Day
day20260706 = mustDay "2026-07-06"
day20260707 = mustDay "2026-07-07"
day20260712 = mustDay "2026-07-12"
day20260720 = mustDay "2026-07-20"
day20260721 = mustDay "2026-07-21"
day20260727 = mustDay "2026-07-27"
day20260803 = mustDay "2026-08-03"
day20260804 = mustDay "2026-08-04"

mustDay :: String -> Day
mustDay value =
  case readDay (pack value) of
    Just day -> day
    Nothing -> error $ "invalid test date: " ++ value
