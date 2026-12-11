<p align="center">
  <img src="docs/assets/readme/logo.png" width="180" alt="FlexCam logo">
</p>

<h1 align="center">FlexCam</h1>

<p align="center">
  A posing booth for bodybuilders on the Mac —<br>
  every camera you own, one shutter, no running back to the keyboard.
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#everything-it-does">Features</a> ·
  <a href="#trigger-modes">Trigger modes</a> ·
  <a href="#pose-library">Pose library</a> ·
  <a href="#ai-coach">AI coach</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="#building">Build it yourself</a> ·
  <a href="#privacy">Privacy</a> ·
  <a href="LICENSE">License</a>
</p>

<p align="center">
  <a href="#building"><img src="https://img.shields.io/badge/macOS-14%2B-black" alt="macOS 14 and newer"></a>
  <a href="#building"><img src="https://img.shields.io/badge/Swift-6-orange" alt="Swift 6"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0--or--later-blue" alt="License GPL 3.0 or later"></a>
</p>

<p align="center">
  <img src="docs/assets/readme/stage-routine.png" width="760" alt="FlexCam during a routine: three camera tiles, the call-out FRONT DOUBLE BICEPS with a countdown at 3, and the sidebar listing the eight mandatory poses">
</p>

Set up your MacBook, plug in a webcam, prop up your iPhone, and step back. FlexCam shows every camera side by side and fires all of them on the same beat, so one front double biceps comes out from every angle at once. It can call out the mandatory poses like a judge and count you in, start a countdown when you flash a peace sign or raise a hand from across the room, or simply wait until you hit a pose and hold it — and then name the photo after the pose it recognized. Switch on the AI coach and it teaches the poses you pick: it shows each one on camera, scores your form, tells you out loud what to fix, shoots when the pose is right, and writes a short note about every photo with Apple Intelligence, on your Mac.

## Install

There's no prebuilt download yet. FlexCam builds from source in about a minute with Xcode installed — see [Building](#building).

## Everything it does

### Cameras
- **Every camera at once** — the built-in FaceTime camera, USB webcams, and your iPhone through Continuity Camera, side by side in a grid that sizes itself to the window.
- **One shutter for all of them** — every active camera fires at the same moment, and the shots from that moment stay together.
- **iPhone when you want it** — off by default, because opening it switches the phone into webcam mode. Flip it on in the sidebar.
- **What you see is what you get** — previews show the full frame, so a portrait-mounted iPhone shows exactly what lands in the photo.
- **Detection camera** — pick the camera that watches for hand signs and poses; it's marked on the stage, and can draw the skeleton it tracks right over the preview.

### Trigger modes
- **Instant** — every active camera fires the moment you press the shutter.
- **Timer** — a 3 to 15 second countdown in big stage numerals, with a tick for the last three seconds.
- **Routine** — calls out each pose by voice, counts down, and shoots. Photos are named after the pose.
- **Hand sign** — show a peace sign or raise a hand above your head to start the countdown, so you never have to walk back to the Mac. Works seated at your desk and from full-body distance.
- **Flex & hold** — hit a pose and hold it still. FlexCam shoots, then waits until you move into the next pose before it's ready again.
- **AI coach** — teaches the poses you pick: shows each one on camera, scores you, speaks corrections, and shoots once the score clears your threshold. See [AI coach](#ai-coach).

### Routines
- **Bodybuilding mandatories** — front double biceps, front lat spread, side chest, back double biceps, back lat spread, side triceps, abdominals and thighs, most muscular.
- **Classic Physique** — front double biceps, side chest, back double biceps, abdominals and thighs, vacuum.
- **Progress check-in** — front, side and back relaxed, plus front and back double biceps, for consistent progress photos.
- **Your own poses** — pick any poses from the library and drag them into the order you want. FlexCam remembers the routine.

### Pose library
- **20 poses** — the eight bodybuilding mandatories, the three quarter turns, classic poses (vacuum, overhead double biceps, front single biceps, hands-on-hips most muscular), legends (Arnold's three-quarter back, the Zane pose, Sergio Oliva's victory pose) and the Men's Physique front and back poses.
- **Shown, not just named** — click a pose and a figure moves from relaxed into the pose, on a loop, with the muscles it shows lit up in gold.
- **How to hit it** — the muscles it targets, four steps, and one coach's tip, in English and German.
- **3D anatomy figure** — a realistic body you can turn by dragging, standing in the pose with the muscles it flexes in red, like an anatomy chart. It shows the pose a routine calls out and the pose Flex & hold recognizes, opens when you click a pose in the sidebar's list, and sits next to the photos of a named pose.
- Open it with the figure button in the toolbar or **⇧⌘P**, or from **Choose Poses…** to build a routine.

<p align="center">
  <img src="docs/assets/readme/pose-library.png" width="760" alt="The pose library: a list of poses grouped into mandatory poses, quarter turns, classic poses, legends and Men's Physique, with Arnold three-quarter back selected, its figure with biceps and back lit in gold, the muscles it shows and four steps to hit it">
</p>

<p align="center">
  <img src="docs/assets/readme/poses.png" width="640" alt="All 20 pose figures in a grid, from front double biceps to the Physique back pose, with the muscles each pose shows in gold">
</p>

<p align="center">
  <img src="docs/assets/readme/mannequins.png" width="640" alt="All 20 poses as a gray 3D anatomy figure in black posing trunks, each with the muscles it flexes in red: chest, shoulders, abs and quads in the front double biceps, upper back, lats and legs in the back poses, abs in the vacuum">
</p>

### AI coach
- **Teaches the poses you pick** — choose any poses from the library and the coach takes you through them one by one, calling out each pose. Skip one with the button on the coach's card.
- **Shows you the pose** — a faded figure plays the pose over the detection camera, standing where you are and sized to your body, so you can copy it. On by default; switch it off in the sidebar.
- **Live form score** — 0 to 100 for how closely your arms match the pose, whether you face the right way (front, side or back), and whether your head and arms fit in the frame and you're centered. One-sided poses count with either arm.
- **Spoken corrections** — "Raise your left elbow", "Take both elbows wider", "Pull your fists together", "Turn sideways to the camera" — the most important one first, without talking over itself or nagging.
- **Shoots at the right moment** — once the score reaches your threshold (75, 85 or 95) and you hold still, every camera fires, the coach reads out the score and calls the next pose.
- **Feedback on every photo** — a short note on what was good and the one thing to fix next, written by Apple's on-device language model on Macs with Apple Intelligence (macOS 26 or later). Elsewhere it falls back to the coach's own tips.

<p align="center">
  <img src="docs/assets/readme/stage-coach.png" width="760" alt="FlexCam's AI coach: a faded double biceps figure over the detection camera, and a card with a score ring at 82, pose 1 of 5 FRONT DOUBLE BICEPS, two corrections, and Apple Intelligence feedback on the last shot">
</p>
<p align="center"><sub>The AI coach teaching a front double biceps: the faded figure shows the pose, the card scores it at 82 and says what to fix.</sub></p>

### Pose recognition
- Recognizes **front and back double biceps, front and back lat spread, side chest, abdominals and thighs, most muscular**, and **front and back relaxed**.
- **Seated or standing** — your legs don't have to be in the picture. Sitting at your desk with the hips hidden, FlexCam judges the upper body: head, shoulders and arms.
- Recognition names photos and, if you want, limits Flex & hold to real poses. A pose only counts once it wins most of the last few frames, and when FlexCam isn't sure, it says nothing rather than guessing.

### Photos
- Saved as JPEG to `~/Pictures/FlexCam/<date>/` (or any folder you pick), named like `FlexCam 2026-12-10 at 18.04.31 Front double biceps - FaceTime HD Camera.jpg`.
- A filmstrip of this session's moments; click one to see every angle side by side, reveal it in Finder, or move it to the Trash.

### Languages
- English and German. Switch in **Settings** (⌘,) and the whole stage updates immediately; call-outs, corrections and the AI coach's notes follow. Pose names stay English in both, just like on stage.

### Keyboard
- **Space** presses the shutter, **Esc** stops a countdown, routine or detection, **⌘1–⌘6** switch modes, **⇧⌘P** opens the pose library.

<p align="center">
  <img src="docs/assets/readme/stage-flex-hold.png" width="760" alt="FlexCam in Flex and hold mode: the detection camera is outlined in gold, the status reads Front double biceps. Hold it, and the shutter ring is two thirds full">
</p>
<p align="center"><sub>Flex & hold: the detection camera recognized a front double biceps, and the ring around the shutter fills while you hold it.</sub></p>

## How it works

macOS has no multi-camera capture session, so FlexCam runs one `AVCaptureSession` per camera, each on its own queue. Pressing the shutter asks every session's `AVCapturePhotoOutput` for a full-quality still at the same time; a camera that doesn't answer within a few seconds falls back to its latest video frame, so one slow webcam never holds up the rest. The iPhone arrives through Continuity Camera as just another capture device.

Detection runs on the detection camera's video frames, about ten times a second. The Vision framework finds body joints first (`VNDetectHumanBodyPoseRequest`), then looks for hands in a square just past each wrist along the forearm (`VNDetectHumanHandPoseRequest` with a region of interest), so even small hands at full-body distance get enough pixels. A peace sign is two extended fingers with the other two folded; a raised hand is a wrist well above the head with the elbow above the shoulder, or, when the fist leaves the top of the frame, an elbow above the face. Distances are measured in torso lengths, shoulders to hips. When you sit at a desk and the hips are hidden, shoulder width and upper arm length stand in for them, and because a 2D projection only ever shortens a length, the longest of these estimates wins. "Holding still" compares the skeleton with where it was half a second earlier, in torso lengths per second, using the second-largest joint movement — a pose change often moves just one arm, and one glitchy joint shouldn't count. Pose recognition is a small set of geometric rules on the 2D skeleton — elbow height, forearm direction, where the wrists are relative to the shoulders and hips, whether the face is visible — and a pose has to win a majority of recent frames before it counts.

The AI coach compares your skeleton with the figure of the pose it's teaching. Each upper arm and forearm is scored by the angle between its direction and the figure's, so the score doesn't depend on how far you are from the camera or how long your arms are; forearms get more slack because they vary more between athletes. The figure is tried to both sides, so one-sided poses count with either arm, and the side that fits best is the one the faded figure shows. Corrections come from which way the worst limb has to move. After a shot, it hands the pose, score and open corrections to Apple's on-device `SystemLanguageModel` (FoundationModels) with instructions in the app's language. FoundationModels is weak-linked, so FlexCam still runs on macOS 14 and 15 and uses its own tips there.

Each pose in the library is a 2D figure in torso units, the way the camera sees it. The animation swings the arms around the shoulder and elbow from a relaxed stance into the pose, so limbs keep their length instead of cutting through the body, and the figure is drawn with a SwiftUI `Canvas`.

Everything else is native SwiftUI, with no third-party dependencies.

## Building

FlexCam runs on macOS 14 or later; building it needs Xcode 26 or later, whose SDK includes FoundationModels. The AI coach's written feedback uses Apple Intelligence when the Mac runs macOS 26 or later with Apple Intelligence turned on.

```sh
./build.sh          # builds build/FlexCam.app
./build.sh --run    # builds and opens it
swift test          # unit tests
```

`build.sh` signs the app with your Apple Development identity if one is in your keychain, so the camera permission survives rebuilds. Without one it signs ad-hoc, and macOS asks for camera access again after each build. Set `SIGN_IDENTITY` to pick a specific identity. Nothing about your identity is stored in the repository.

The icon and the README images are generated:

```sh
swift scripts/render-icon.swift          # Resources/AppIcon.icns and the README logo
scripts/render-readme-screenshots.sh     # README screenshots, drawn from the real views
```

The screenshots use placeholder art and generic camera names instead of real camera frames.

## Privacy

FlexCam is local-only: no account, no analytics, no network access at all. Camera frames are analyzed in memory on your Mac and thrown away; the only thing ever written to disk is a photo you took, in the folder you chose. Routine call-outs and the coach's corrections use the speech voices built into macOS. The AI coach's feedback comes from Apple's on-device model; it only ever sees the pose name, the score and the list of corrections — never an image — and nothing leaves your Mac.

The only permission FlexCam asks for is the camera. It isn't sandboxed, but it only touches the cameras you switch on and its photo folder.

## License

[GPL 3.0 or later](LICENSE), copyright © 2026 Daan Fenske.

The 3D anatomy figure is adapted from BodyParts3D, © The Database Center for Life Science, licensed under [CC Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/). See [Resources/Anatomy](Resources/Anatomy/README.md) for what was changed and how to rebuild it.
