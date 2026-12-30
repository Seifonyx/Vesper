# What's New in Vesper

Each release's notes, newest first, as people read them in the update screen and on GitHub. A release takes the
section under its version (harness/publish.sh); a version with none says "Performance and stability improvements."
Written for the people who use Vesper: what they will see or can now do, in a line each, under New, Improved or Fixed.
A release (0.61, 0.62, ...) is the one everyone gets, so its section covers everything since the previous release;
the test builds between (0.61.0.1, 0.61.0.2, ...) keep their own sections.

## 0.63.0.10
### Fixed
- Your Library: folders and Local Files now get their matching dark pictures with a light blue symbol, which 0.63.0.9 promised but did not draw.

## 0.63.0.9
### Improved
- Home, the player, the song menu and Your Library now match Vesper's own pages: song names, shelf names and menu titles are in Vesper's lettering.
- Home: shortcuts and the listening card lose their faint outline, so the only outline is on what's playing.
- Sound, inside the song menu: each group is on its own card, and what you picked is light blue.
- Your Library: folders and Local Files have matching pictures, and the thin lines between rows are gone.
- "Import Local Canvas" in the song menu is now "Add your own video".
### Fixed
- The Device logs page has a back button.

## 0.63.0.8
### New
- Vesper's settings are nine places instead of a long list: Sound, Player, Lyrics, Screens, Lock Screen, Your music, Listen together, Privacy & ads and About Vesper. Everything that was there still is; labs and flags are inside About Vesper.
### Improved
- One look for every page of Vesper's: the same titles, cards, colours and text sizes.
- One look for every pop-up: the update, Cut a part, Edit info, song meanings, concerts, AirPods gestures and the rest have the same title and buttons.
- A page with nothing on it yet says what will show there and how to add it.
- Lock Screen settings are on one page, and so are the mini player's.
- Switches for the parts of a screen all read the same way now: on shows it, off hides it. What you had hidden stays hidden.
- 3D Themes, Radio and Podcasts are redrawn to match, and settings are worded plainly, the same way everywhere.
### Fixed
- Settings that were listed twice are in one place.
- Cards that could not be seen on a black page now can.

## 0.63.0.7
### Fixed
- A local song you renamed in Edit info now shows its new name in Local Files and in playlists, not only in the player. Its new artist shows there too.

## 0.63.0.6
### Fixed
- Cut a part: the start and end times stay on one line, and both ends of a short part can be told apart.

## 0.63.0.5
### New
- Cut a part: in a song's options, cut out the parts you don't want (a long intro, a skit, an outro). Set where the part starts and ends by dragging, a second at a time, or with Start here and End here as the song plays, then Listen to hear the jump. The parts are skipped every time the song plays, and one that runs to the end goes on to the next song.
- Settings > Vesper > Cut parts lists every song with parts cut, and puts a song's parts back.

## 0.63.0.4
### New
- Warm up as Vesper opens (Settings > Vesper > About, on by default): in Vesper's first seconds, Spotify's screens are got ready in the background, so they should hold still less the first time they open.

## 0.63.0.3
### Improved
- The stutter log says whether Vesper's own code was part of each stutter.

## 0.63.0.2
### Improved
- The stutter log also says what Vesper and Spotify were doing during each stutter, so the slow parts can be found and fixed.

## 0.63.0.1
### New
- AirPods gestures starts with Double-tap left and right: how to make the left AirPod go back a song and the right one skip to the next, for AirPods 1st and 2nd generation, with a button to Settings.
### Improved
- Vesper's settings pages open faster: each row's icon is drawn once and kept, instead of again every time a page opens.
- The stutter log also notes how much memory Vesper uses, every 30 seconds.
### Fixed
- A screen recording you add to a report, or send with a test, is made small enough to send; it could fail before.

## 0.63
Everything since 0.62, confirmed on a phone.
### New
- Vesper's own mark, a brushed line of sound whose loudest swing is a V. It draws itself as Vesper opens, in place of Spotify's logo, wherever Vesper is waiting instead of a spinning wheel, and when you pull Home down to refresh.
- Every song keeps its own sound: Boost, Reverb, speed, pitch and every Audio Lab effect you set while a song plays come back each time it plays. They're under a song's ⋯ > Sound; your headphones' correction stays on for every song.
- Boost makes songs louder, up to 12 dB, without crackling.
- A new options sheet for songs and playlists: it slides up with the three things you do most as big buttons, then short named groups. A playlist's options went from 20 rows to 11.
- A Vesper app icon, and a home screen widget with what's playing, its cover, and play, previous and next, in small, medium and on the Lock Screen. The Live Activity shows Vesper's mark and colour too. These need a new IPA.
- Vesper's playing sign beside the song that's playing, in place of Spotify's moving bars.
- Send a report from Settings > About, or by shaking the phone: your log, setup and the screen you were on go to Vesper in one tap, with a screen recording if you like.
- After an update, a What's New sheet shows the main changes once.
- Home greets you with a line for the hour, like "Late one tonight" after midnight.
- Search in Settings finds a switch by any of its words.
- A Now card at the top of Settings shows your sound, lyrics source, lock screen and AutoMix at a glance.
### Improved
- Updates in LiveContainer sign themselves and reopen Vesper, with no Force Sign.
- Vesper's colour is starlight, a pale silver-blue, kept for what's on, chosen or playing. Big titles are in Apple's serif, New York, and Vesper has its own tab icons.
- One Vesper look on every phone: the player's background, the lyrics style, Home's colour and the player's layout are Vesper's own, so their settings are gone.
- Settings are grouped by where they act: Listening, Screens, Outside the app, Your music, Advanced and About. One bar at the bottom counts the changes waiting for a restart, and every switch says what it does.
- The playing bar's progress is a fine line along its lower edge, curving into both corners: lit while the song plays, dim when it's paused.
- Pictures still loading show Vesper's faint mark instead of grey boxes, and offline, error and empty screens speak in Vesper's words with its pixel player.
- Saving a song draws Vesper's checkmark, and saving and skipping have Vesper's own two-beat vibrations.
- The queue is drawn on glass, with clear rows and quiet drag handles.
### Fixed
- Spotify's green logo no longer shows when Vesper opens.
- After an update, Vesper no longer says it closed unexpectedly.
- Audio Lab, Karaoke, music vibrations and the visualiser work when Spotify runs inside LiveContainer.
- Dragging the Boost slider no longer closes the song's options.

## 0.62.0.25
### Improved
- A check that updates installed by 0.62.0.24 sign themselves and reopen Vesper with no Force Sign; nothing else changes.

## 0.62.0.24
### Fixed
- Updates in LiveContainer now sign themselves: 0.62.0.23 found LiveContainer's signer but could not start it, because it needs a library from LiveContainer's own folder.

## 0.62.0.23
### Improved
- A check that updates install, sign themselves and reopen Vesper with no Force Sign; nothing else changes.

## 0.62.0.22
### Fixed
- Updates in LiveContainer now sign themselves: 0.62.0.20 and 0.62.0.21 still needed a Force Sign, because they looked for LiveContainer's signer in the wrong place.

## 0.62.0.21
### Fixed
- Spotify's green logo no longer shows when Vesper opens: Spotify's launch screen is plain black, and Vesper's mark stays until Spotify is ready, then goes straight into Home.

## 0.62.0.20
### Improved
- Vesper's mark draws itself and fades smoothly as Vesper opens, even while Spotify is still busy starting.
- Updates in LiveContainer sign themselves and reopen Vesper, with no Force Sign, also when Vesper is installed inside the app.

## 0.62.0.19
### Fixed
- Vesper's mark now draws itself when Vesper opens in LiveContainer; 0.62.0.18 still showed Spotify's green logo.

## 0.62.0.18
### Fixed
- Vesper's mark draws itself again when Vesper opens in LiveContainer, in place of Spotify's green logo.

## 0.62.0.17
### New
- Every song keeps its own sound: Boost, Reverb, speed, pitch and every Audio Lab effect you set while a song plays stay with that song and come back each time it plays. Other songs play as they are.
- Audio Lab opens from a song's ⋯ > Sound > Equalizer and effects, named for the song, with Reset this song's sound.
### Improved
- Your headphones' correction (Graphic EQ and AutoEq) and Fade on pause stay on for every song.
- The sound you had set for every song is saved as the preset "My sound", one tap away in Audio Lab's presets.
- Audio Lab is no longer in Settings, and the Sound panel's Keep for This Song switch is gone: every song is kept now.

## 0.62.0.16
### New
- Vesper's home screen widget: what's playing with its cover, play, previous and next in starlight, in small, medium and on the Lock Screen (needs a new IPA).
- Send a report from Settings > About, or shake the phone: your log, setup and the screen you were on go to Vesper in one tap, a screen recording too if you like.
- What's New: after an update a sheet shows the three main changes once, with the pixel player.
- Home greets you with a line for the hour, like "Late one tonight" after midnight.
- Pulling Home down to refresh draws Vesper's mark stroke by stroke.
- Vesper's own tab icons: the tab you're on is filled, the others outlined.
- Search in Settings, also inside Spotify's Settings, finds a switch by any of its words, colour or color, dark for AMOLED.
- Switches that change a look show a small before and after under them.
### Improved
- One restart bar at the bottom of Settings counts the changes that wait for a restart, with Restart, instead of a note under each switch.
- Every switch has a plain line saying what it does.
- Times and counts keep still as their numbers change.
- The queue is drawn on glass with Vesper's serif title and headings, its rows clear and its drag handles quiet.
- The last sparkle icons are gone.

## 0.62.0.15
### New
- Vesper opens with its mark drawing itself on black for a moment, then Spotify fades in.
- Pictures still loading show Vesper's faint mark on graphite instead of grey boxes.
- Saving a song draws Vesper's own brushed checkmark.
- Offline, error and empty screens speak in Vesper's words, with its pixel player above them, and Vesper's own empty lists (blocked artists, downloads, audio files) show it too.
- A Recap you share carries Vesper's mark and name in its corner.
- Saving and skipping have Vesper's own two-beat vibrations.
- A Vesper app icon: the mark in starlight on navy (needs a new IPA).
- The Live Activity shows Vesper's mark and colour instead of the note and Spotify's green (needs a new IPA).
- A Now card at the top of Settings shows your sound, lyrics source, lock screen and AutoMix at a glance; tap a line to open it.
### Improved
- Vesper's colour is a touch brighter starlight, and it's kept for what's on, chosen or playing; Play buttons, ticket links and the A-Z index are white or grey.
- Big titles (Home, Search, Library, a playlist's or album's name, Vesper's own) are set in Apple's serif, New York.
- Buttons on playlist, album and artist pages use Apple's icons throughout.
- Settings are grouped by where they act: Listening, Screens, Outside the app, Your music, Advanced and About.
- Playlists, Albums and Artists settings are one Pages page; Appearance is gone, with the look switch at the top of Screens, Home's look on Home, and the rest in Colour & type.
- Web Jam and Flashlight sync moved into Labs, and the More page's two switches into About.

## 0.62.0.14
### Improved
- Every option in the options sheet has its icon, the switches, the lyrics sources and Delete included.
- The playing bar's progress is a fine line along the bar's lower edge, curving up into both corners with the glass. It's lit while the song plays, dims when you pause, and glides when you skip ahead.
- Vesper's colour is calmer: a pale silver-blue instead of the strong blue, on switches, play buttons, checkmarks and the chosen tab.

## 0.62.0.13
### Improved
- The options sheet really slides now: it rises from the bottom instead of appearing at once, and closes by sliding down before anything else happens, without jumping.
- Dragging the sheet down anywhere closes it, even on a playlist's long sheet, where it used to scroll the list instead.
- The sheet is more compact, so a playlist's options fit on the screen.
### Fixed
- A playlist's options no longer flicker with two copies of the rows as they load.
- A song's options show its artist once.

## 0.62.0.12
### Improved
- The options sheet moves smoothly: it rises once, complete, slides all the way down when it closes (carrying on at your finger's speed when you drag it), its shadow follows it as it grows, and Sound and Lyrics slide in without a stutter.
- The options sheet is Liquid Glass, lightly tinted with Vesper's graphite: what's behind shows through and its edge catches the light, while the words stay easy to read.
- Sound's presets fit their names ("Slowed + reverb" is no longer cut).
### Fixed
- A playlist's options no longer risk doing the wrong thing: several of Spotify's rows share a number, and the sheet now tells them apart by their names too.

## 0.62.0.11
### New
- A new options sheet for a song and a playlist. It rises from the bottom with the song or playlist at the top, the three things you do most as big buttons, then a few named groups where every name fits on one line. Sound and Lyrics open as their own page inside the sheet, and rarely used options sit under More.
- A playlist's options went from 20 rows to 11: Edit, In your library (Downloaded, Private and On your profile are now switches), More, and Delete on its own.
- Lyrics Timing, Source and Background blur are now one Lyrics page. Lock Screen Style left the song's options; it's in Settings › Lock Screen.
### Fixed
- Dragging the Boost slider no longer closes the song's options.

## 0.62.0.10
### Improved
- Test builds: the test's banner at the top can be tapped or swiped up to tuck it into a small pill at the edge of the screen, and tapped to bring it back. It comes back by itself with the next instruction, and keeps out of the way while you make a screen recording for a test.

## 0.62.0.9
### Improved
- Boost moved into the song's ⋯ menu, under Sound, next to Reverb. It stays as you set it for every song until you change it.
- Sound (what was Speed, pitch and reverb) is grouped: Loudness (Boost, Reverb), Speed and pitch, and This song.

## 0.62.0.8
### New
- Boost: drag it in Vesper's settings and songs get louder, up to 12 dB, without crackling. Vesper holds every peak just under the point where sound clips.
- The playing bar's progress line is Vesper's wave: what you've heard swings gently in Vesper's blue while the song plays, and lies flat when it's paused.
### Improved
- One Vesper look on every phone. Vesper's blue is the colour everywhere, in both looks, and the playing sign is always Vesper's mark.
- The player's background, the lyrics style, Home's colour and the player's layout are Vesper's own now, so their pickers, sliders and switches are gone from settings. Anything you had changed goes back to Vesper's look once.
### Fixed
- Audio Lab, Karaoke, music vibrations and the visualiser now work when Spotify runs inside LiveContainer, where they were left out before.

## 0.62.0.5
### Fixed
- After an update, Vesper no longer says it closed unexpectedly: restarting to finish the update is no longer taken for a crash.
- Test builds: a test's photos show the screen again, instead of black behind the test's banner.

## 0.62.0.4
### Improved
- Test builds: a test sent for a newer build waits until your phone has that build, instead of running on the one you have.

## 0.62.0.3
### New
- Vesper's playing sign: beside the song that's playing, in playlists, albums and Home's shortcuts, Vesper's mark replaces Spotify's moving bars. Its wave moves while the song plays and stands still when it's paused. Turn it off under Appearance > Vesper's playing sign.

## 0.62.0.2
### New
- Vesper's mark draws itself wherever Vesper is waiting, in place of the spinning wheel: the player's menu, headphone presets, font downloads, Listen and finding a local file's details.
- The welcome tour opens with Vesper's mark drawing itself, and About shows Vesper's pixel music player.
- After an unexpected close, Vesper's notice is its own sheet with the pixel player unplugged, instead of a plain alert.
### Improved
- Vesper's mark is bolder, as heavy as its name beside it, with the V a little wider.
- AutoMix has its own symbol, two paths merging, so it no longer looks like Vesper's mark.

## 0.62.0.1
### New
- Vesper's own mark: a brushed line of sound whose loudest swing is a V, leaning a little. It stands before Vesper's name at the top of its settings, and draws itself while Vesper checks for an update.
- Vesper's pixel music player: the update screen shows it with Vesper's mark on its screen, and Saved Lyrics shows it while nothing is saved yet.

## 0.62
Everything since 0.61, confirmed on a phone.
### New
- Vesper's own look: graphite instead of glass on Home's shortcuts and top picks, a deep navy at the top of Home, Search and Your Library, and the tab bar, the playing bar and the round buttons beside them in graphite. The tab you're on has a navy plate, and the Home shortcut that's playing has a navy outline.
- A navy Lyrics card at the bottom of the player shows the line being sung; tap it for the lyrics. Turn it off under Player > Lyrics card.
- Page titles, Home's headings and the Vesper title in Settings in Vesper's own typeface, Schibsted Grotesk.
- The player's progress line draws the part you've heard as bars, as loud as it played. Turn it off under Player > Loudness progress line.
- Lyrics on the lock screen, looking like the Lyrics page: the same bold lines, the sung words filling and glowing white, the other lines blurring more the further they are from the one being sung, over the cover's colours.
- Lyrics offline: downloading a playlist, album or Liked Songs with Spotify's Download button saves their lyrics too, so they show with no connection, lock screen included. Save Lyrics is also in the ⋯ menu of any playlist, album or the player, for songs you haven't downloaded.
- Saved lyrics (Lyrics > Offline): what's saving now with a progress bar, what's waiting, and every playlist and album saved by name. Open one to save the songs still missing or delete its lyrics. Three songs are saved at a time.
- Last.fm scrobbling, under Player > Last.fm with your own Last.fm API account.
- Bring a playlist over: paste an Apple Music, YouTube Music or Deezer link under Listen > Import a playlist.
- Listening this week on Home: your listening time so far against last week, with a bar for each day.
- Slowed + reverb and Nightcore in one tap, at the top of Speed, pitch and reverb in the player's menu.
- Lyrics timing for each song: nudge a song's lyrics earlier or later from the player's menu; Vesper remembers it.
- The line being sung shows in the playing bar in place of the artist's name (Playing bar > Sung line in the bar).
- Lyrics can light up whole words at a time, and the lines can scroll faster or slower: Lyrics look > Word fill and Line scroll.
- Sing works over AirPlay.
- If Vesper closes unexpectedly or freezes, the next time it opens it offers the log from just before, including where it was stuck.
### Improved
- Lock screen lyrics start moving about a second after the screen comes on, and stay in time with the song after the screen has been off.
- Covers and your player background picture use far less memory.
### Fixed
- Opening Settings could freeze the app until iOS closed it.
- Lock screen lyrics no longer stand still for the first seconds of a song, or fall behind after the screen turns off mid-song.
- Deleting saved lyrics asks first.

## 0.61.0.9
### Improved
- Lock screen lyrics start moving about a second after the screen comes on, instead of three: the first bit is drawn very short so it's ready almost at once, and the next ones get longer.

## 0.61.0.8
### Fixed
- A test's instructions now show in full: the bar at the top wraps them over as many lines as they need, instead of cutting out the middle.
- A test's results no longer come late when the phone is locked during it: its timers kept stopping while the phone slept, so a 5-minute wait could take 17.
- Lock screen lyrics start moving on time at the start of a song even when the phone is busy: the first moving part is planned once the first still is up, when the time it took is known.

## 0.61.0.7
### New
- If the app ever freezes, its log now says where it was stuck, so the report after it closes can show what went wrong.
### Fixed
- Opening Settings could freeze the app until iOS closed it: Vesper's rows being fitted into Spotify's list over and over. That is now stopped after a moment.
- After the screen comes back on, lock screen lyrics start moving again sooner: the first moving part is planned for how fast your phone actually draws it, and one that would come too late is dropped at once instead of holding up the next.
- When a song starts, lock screen lyrics no longer stand still for the first 10 seconds: the first moving part is planned for the extra time the very first one takes.
- A test no longer stops when the app is busy for a few seconds.

## 0.61.0.6
### New
- Tests can send the lock screen's lyrics exactly as the lock screen plays them, so checking the lock screen needs no screen recording.

## 0.61.0.5
### New
- Test runs (with Test builds on) are recorded as video instead of pictures, and a test can ask you for your own screen recording, lock screen included, which is sent with its results. iOS asks once to allow the recording.
### Improved
- Lock screen lyrics now look like the Lyrics page: the same bold lines and spacing, the sung words glowing white, the other lines blurring more the further they are from the one being sung, and the cover's colours behind them instead of a dark blue veil. The words fill and the lines move more smoothly.
- Saving lyrics, simpler: Lyrics > Offline > Saved lyrics shows what's saving now (with a progress bar, and a tap stops it), what's waiting, and every playlist and album saved by name with how many of its songs have lyrics. Open one to see its songs, save the ones still missing, or delete its lyrics. Songs saved as you played are listed on their own.
- Saving is about three times faster: three songs at a time.
- The ⋯ menu of a playlist, album or the player says Save Lyrics, or Update Saved Lyrics once saved, with what it's doing underneath.
- Lyrics > Offline is down to three rows: Saved lyrics, Save with downloads, and Save songs as you play.
### Fixed
- Lock screen lyrics no longer fall behind after the screen turns off mid-song: when it comes back on, the line being sung shows at once and the moving lyrics pick up from there a moment later.

## 0.61.0.4
### New
- Save Lyrics of This Playlist (or Album, or Liked Songs) is in the ⋯ menu on the playlist's or album's own page, as well as the player's ⋯.
- Saved lyrics lists the songs whose lyrics are kept, by name and artist. Tap one to delete its lyrics.
### Improved
- Lyrics on the lock screen move the way Apple Music's do: each word fills white as it's sung instead of popping on, the lines glide up a moment before the next one is sung, rippling one after another, and the lines not being sung are softly blurred. The words are a little larger, and the clips are a fraction of the size, so they load in time.
### Fixed
- Deleting saved lyrics asks first, for one song and for all of them. After deleting all, downloaded playlists save their lyrics again when you open them.

## 0.61.0.3
### New
- Lyrics offline: downloading a playlist, album or Liked Songs with Spotify's Download button saves their lyrics too, so they show with no connection, on the lock screen too. Playlists you downloaded before save the lyrics they're missing when you open them. Turn it off under Lyrics > Offline > Save with downloads.
- Lyrics for songs you haven't downloaded: in the player's menu, Save Lyrics of This Playlist (or album, or Liked Songs). Lyrics > Offline shows what's saved.
### Improved
- Lyrics on the lock screen, in the Lyrics look: a stretch of the song at a time, the lines scrolling up as they're sung and each word lighting as it starts, over the cover blurred under dark navy. The lock screen changes picture a few times a minute instead of every line, so it no longer flashes the plain cover, falls behind or stops.
- Lyrics saved earlier now show even with Save as you play turned off.

## 0.61.0.2
### New
- Last.fm scrobbling: songs you play go to your Last.fm profile, and Last.fm shows what's playing now. Connect it under Player > Last.fm with your own Last.fm API account; the sign-in stays in this iPhone's Keychain.
- Bring a playlist over: paste an Apple Music, YouTube Music or Deezer playlist or album link under Listen > Import a playlist, and the songs found on Spotify become a new private playlist.
- Listening this week on Home: your listening time so far, against last week, with a bar for each day. Tap it for Listening stats; turn it off under Home > Listening this week.
- Slowed + reverb and Nightcore in one tap, at the top of Speed, pitch and reverb in the player's menu.
- Lyrics timing for each song: in the player's menu, nudge a song's lyrics earlier or later in quarter seconds; Vesper remembers it for that song.
- The line being sung shows in the playing bar in place of the artist's name. Turn it off under Playing bar > Sung line in the bar.
- Lyrics can light up whole words at a time instead of sweeping, and the lines can scroll faster or slower: Lyrics look > Word fill and Line scroll.
- Sing works over AirPlay.
- If Vesper closes unexpectedly, it offers the log from just before the next time it opens, and keeps it under Mod > Last unexpected close.
- Stutter log (Mod): notes in Device logs each time the screen freezes for a tenth of a second or more, and the view that was being laid out.
### Improved
- Covers and your player background picture are decoded at the size they are shown, so the playing bar's cover uses a small part of the memory it did.

## 0.61.0.1
### New
- Vesper's own look: graphite instead of glass on Home's shortcuts and top picks (no more colours taken from the covers), a deep navy at the top of Home, Search and Your Library, and the tab bar, the playing bar and the round buttons beside them in graphite.
- The Home shortcut that's playing has a navy outline and its name in navy.
- A navy Lyrics card at the bottom of the player shows the line being sung; tap it for the lyrics. Turn it off under Player > Lyrics card.
- Page titles and Home's headings, and the Vesper title in Settings, in Vesper's own typeface, Schibsted Grotesk.
- The player's progress line draws the part you've heard as bars, as loud as it played; the rest is a dotted line. Hold it to scrub as before. Turn it off under Player > Loudness progress line.
### Improved
- The tab you're on has a navy plate and a lighter navy symbol, and the playing bar's progress line is navy.
- Home's top colour can still follow your top pick, the song or a colour of your own: Settings > Home > Top gradient.

## 0.61
Everything since 0.60.6.37, confirmed on a phone.
### New
- TaurusX is now Vesper: the same app and settings under its new name, still built on Taurus, in Vesper's navy instead of bright green. A colour you picked yourself stays as it is.
- Radio: thousands of internet stations, the popular ones and search, with favourites and the song that's on now. In Vesper's settings under Listen, or add it as a tab.
- Podcasts: search any show, follow it, and play its episodes. Vesper remembers where you stopped. Also a tab you can add ("Any podcast").
- Local Canvas: pick a video from the player's menu to play over a local song's cover.
- 8D audio, Flashlight sync (your flashlight pulses with the music) and 3D Themes.
- A redesigned update screen, with What's New for every version since yours, the download size and the version you have.
### Improved
- Settings are one page: Spotify's settings under a Spotify title, Vesper's under a Vesper title in one plain list, and Log out at the very end.
- Update is the first row of Vesper's settings: it shows when a newer version is out and installs it.
- Plainer names: Audio effects is now Audio Lab, Navbar is Tab bar, Misc is More.
- The player's lyrics button sits clear of the card below it, and the meanings sheet has a Close button.
- Library filter pills follow your accent colour, and animated album covers stop cleanly when you leave the page.
### Fixed
- VoiceOver reads the tab names (Home, Search, Your Library) in the glass tab bar.
- Tapping Play no longer seeks within the song, and speed and pitch reset correctly when playback restarts.
- No more duplicate rows in the long-press menu or stray "Playing Song" label on the player.
- DJ sessions are recognised more reliably.

## 0.60.6.65
### Improved
- Settings are one page: Spotify's settings under a Spotify title, Vesper's under a Vesper title in one plain list, and Log out at the very end.
- Update is the first row of Vesper's settings: it shows when a newer version is out and installs it.
### Fixed
- VoiceOver reads the tab names (Home, Search, Your Library) in the glass tab bar.

## 0.60.6.62
### New
- TaurusX is now Vesper: the same app and settings under its new name, still built on Taurus.
- The redesign's colour is Vesper's navy instead of bright green. A colour you picked yourself stays as it is.
- Radio: thousands of internet stations, the popular ones and search, with favourites and the song that's on now. In Vesper's settings under Listen, or add it as a tab.
- Podcasts: search any show, follow it, and play its episodes. Vesper remembers where you stopped. Also a tab you can add ("Any podcast").
### Improved
- Settings are regrouped into Sound, Player, Listen, Look and Advanced, with plainer names: Audio effects is now Audio Lab, Navbar is Tab bar, Misc is More.
- The four cards at the top of Vesper's settings are Audio Lab, Radio, Lock Screen and AutoMix.
- Vesper's settings now look like Spotify's own: the same type, sizes, greys and icons, in one list with Spotify's settings.

## 0.60.6.61
### New
- A redesigned update screen, with What's New for every version since yours, the download size and the version you have.
### Improved
- TaurusX settings live in one place, Settings. The extra entry in the side menu is gone.

## 0.60.6.60
### New
- Tests wait in a card at the top of the screen. Start one when you're ready, or swipe the card up to tuck it into a small pill you can move and bring back any time.
### Improved
- A running test shows a progress ring and the time left, then a clear finished or stopped state.

## 0.60.6.59
### Fixed
- Test results now always arrive, even when Spotify closes during a test.

## 0.60.6.58
### New
- Local Canvas: pick a video from the player's menu to play over a local song's cover.
- 8D audio.
- Flashlight sync: your flashlight pulses along with the music.
- 3D Themes.
### Improved
- The player's lyrics button sits clear of the card below it, and the meanings sheet has a Close button.
- Leaving the lyrics page leaves nothing behind on the player.
- Library filter pills follow your accent colour.
- Animated album covers stop cleanly when you leave the page.
### Fixed
- Tapping Play no longer seeks within the song.
- Speed and pitch reset correctly when playback restarts.
- Duplicate rows no longer appear in the long-press menu.
- A stray "Playing Song" label no longer shows on the player.
- DJ sessions are recognised more reliably.
