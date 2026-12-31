# Español – Spanish for Barcelona (Flutter)

## Install it on your Android phone

You need a computer with Flutter and the Android tools. Check with `flutter doctor`: the "Flutter" and "Android toolchain" lines should have a green tick.

**1. Create the Android folder.** Unzip, open a terminal inside the `spanish_app` folder, and run:

```bash
flutter create . --platforms=android
flutter pub get
```

This does not replace the app's own files. If you later see an error about `MyApp` in `test/widget_test.dart`, delete that file. It is only Flutter's example.

**2. Edit `android/app/src/main/AndroidManifest.xml`.** Add this line just above `<application`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

Then find the `<queries>` block near the end of the file and add this inside it (if there is no `<queries>` block, create one just above `<application`):

```xml
<intent>
    <action android:name="android.intent.action.TTS_SERVICE"/>
</intent>
```

The first is for downloading lessons. The second is for the sound.

**3. Prepare the phone.** Settings > About phone > tap "Build number" 7 times. Then in Developer options, turn on "USB debugging". Connect the cable and accept the message on the phone.

**4. Install.**

```bash
flutter devices          # your phone should be in the list
flutter run --release
```

The app stays on the phone after you remove the cable.

**Without a cable:** run `flutter build apk --release`, send yourself `build/app/outputs/flutter-apk/app-release.apk`, open it on the phone and allow the installation.

**5. Spanish voice.** In the phone settings, search for "text-to-speech" and install Spanish (Spain).

## Test it (5 minutes)

- Today shows "10 cards to review" and one big button.
- Cards: flip one, you hear Spanish. Tap "Again" once: that card comes back before the end.
- Finish the cards: you see "¡Racha de 1 día!".
- Listening: you hear a phrase and no text, until you tap "Show meaning".
- Weak points: 9 questions, then a score.
- Story: tap a word, you hear it and see the meaning at the bottom.
- Close the app and open it again: your streak is still there.
- Settings (top right): "Copy backup" works.

## How it works

- **Cards:** at most 10 new cards a day, plus reviews. Right answers come back after 1, 3, 7, 14, then 30 days. "Extra practice" never changes this schedule.
- **Streak (racha):** a day counts when you finish your cards. Days without cards never break it. One freeze covers a missed day, and a new one comes 7 days after that day. A study day ends at 5 am, so late evenings count.
- **Listening:** 10 phrases. The ones you missed come back more often.
- **Weak points:** 9 questions from `drills` in the lessons file. The topic with the most mistakes gets more questions.
- **Speaking:** repeat phrases after the voice, then play a conversation. The phone checks the words, not the accent.
- **Videos:** YouTube videos in YouTube's own player, with questions about what you heard and one grammar rule each.
- **Reminder:** one notification a day (10 pm, change it in Settings), none on days when you studied.
- **Pictures:** Microsoft Fluent Emoji (MIT licence), in `assets/pictures/`.
- **Colours:** blue for un / el, pink for una / la. The app follows the phone's dark mode. All colours are in `lib/theme.dart`.

## New lessons

The app downloads `assets/content.json` from this repo each time it opens. To add a lesson, change that file and raise `"version"`. No new APK is needed.

When the code changes, GitHub builds a new APK. It is on the Releases page.

## Lessons file (`assets/content.json`)

- `words`: `{session, es, en, note?}`
- `rules`: `{session, title, summary, examples[], quiz[]}`
- `stories`: `{session, title, text, glossary{word: meaning}, questions[]}` (glossary words in lowercase)
- `drills`: `{id, title, tip, items[]}`
- `topics`: `{id, title, img}`; each word can have `topic` and `img` (an emoji)
- `roleplays`: `{id, title, place, img, turns[{say, sayEn, task, en, answers[]}]}`
- `videos`: `{id (YouTube), title, channel, level, minutes, about, words{}, questions[], rule}`; video questions also have `promptEn`, `optionsEn[]` and `at` (second in the video)
- quiz items, questions and drill items: `{prompt, options[], answer (position, starting at 0), explain?}`

## Developer notes

Run the tests with `flutter test test/logic_test.dart`. Font: Atkinson Hyperlegible Next (SIL Open Font License, see `assets/fonts/OFL.txt`).
