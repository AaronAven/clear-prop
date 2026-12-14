# Clear Prop

A native iOS study companion for the FAA Part 107 knowledge test. A Shortcuts automation turns opening a selected app into a chance to answer practice questions.

## Run the prototype

Open `ClearProp.xcodeproj` in Xcode, select an iPhone simulator running iOS 17 or later and run the ClearProp scheme. Choose **Skip, load a sample pilot** to explore the flight deck, question drills and logbook. For a physical device, choose your own signing team and unique bundle identifier.

## How it works

- SwiftUI renders the flight deck, readiness by topic and review history.
- SceneKit renders the drone on the welcome screen.
- The question bank lives in `ClearProp/Resources/questions.json`. Parameterised practice questions are generated in Swift.
- App Intents connect to user-configured Shortcuts. This prototype does not enforce a system-wide Screen Time restriction.

Independent study project. The sample progress is fictional. Refer to official FAA materials for exam preparation and current regulations.
