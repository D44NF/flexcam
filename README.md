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

Set up your MacBook, plug in a webcam, prop up your iPhone, and step back. FlexCam shows every camera side by side and fires all of them on the same beat, so one front double biceps comes out from every angle at once. It can call out the mandatory poses like a judge and count you in, start a countdown when you flash a peace sign from across the room, or simply wait until you hit a pose and hold it — and then name the photo after the pose it recognized.

## Install

There's no prebuilt download yet. FlexCam builds from source in about a minute with Xcode installed — see [Building](#building).

## Everything it does

### Cameras
- **Every camera at once** — the built-in FaceTime camera, USB webcams, and your iPhone through Continuity Camera, side by side in a grid that sizes itself to the window.
- **One shutter for all of them** — every active camera fires at the same moment, and the shots from that moment stay together.
- **iPhone when you want it** — off by default, because opening it switches the phone into webcam mode. Flip it on in the sidebar.
- **What you see is what you get** — previews show the full frame, so a portrait-mounted iPhone shows exactly what lands in the photo.
- **Detection camera** — pick the camera that watches for hand signs and poses; it's marked on the stage.

### Trigger modes
- **Instant** — every active camera fires the moment you press the shutter.
- **Timer** — a 3 to 15 second countdown in big stage numerals, with a tick for the last three seconds.
- **Routine** — calls out each pose by voice, counts down, and shoots. Photos are named after the pose.
- **Hand sign** — show a peace sign to the detection camera to start the countdown, so you never have to walk back to the Mac.
- **Flex & hold** — hit a pose and hold it still. FlexCam shoots, then waits until you move into the next pose before it's ready again.

### Routines
- **Bodybuilding mandatories** — front double biceps, front lat spread, side chest, back double biceps, back lat spread, side triceps, abdominals and thighs, most muscular.
- **Classic Physique** — front double biceps, side chest, back double biceps, abdominals and thighs, favorite classic pose.
- **Progress check-in** — front, side and back relaxed, plus front and back double biceps, for consistent progress photos.

### Pose recognition
- Recognizes **front and back double biceps, front and back lat spread, side chest, abdominals and thighs, most muscular**, and **front and back relaxed**.
- Recognition only names photos and, if you want, limits Flex & hold to real poses. When it isn't sure, it says nothing rather than guessing.

### Photos
- Saved as JPEG to `~/Pictures/FlexCam/<date>/` (or any folder you pick), named like `FlexCam 2026-12-10 at 18.04.31 Front double biceps - FaceTime HD Camera.jpg`.
- A filmstrip of this session's moments; click one to see every angle side by side, reveal it in Finder, or move it to the Trash.

### Languages
- English and German. Switch in **Settings** (⌘,) and the whole stage updates immediately. Pose names stay English in both, just like on stage.

### Keyboard
- **Space** presses the shutter, **Esc** stops a countdown, routine or detection, **⌘1–⌘5** switch modes.

<p align="center">
  <img src="docs/assets/readme/stage-flex-hold.png" width="760" alt="FlexCam in Flex and hold mode: the detection camera is outlined in gold, the status reads Front double biceps. Hold it, and the shutter ring is two thirds full">
</p>
<p align="center"><sub>Flex & hold: the detection camera recognized a front double biceps, and the ring around the shutter fills while you hold it.</sub></p>

## How it works

macOS has no multi-camera capture session, so FlexCam runs one `AVCaptureSession` per camera, each on its own queue. Pressing the shutter asks every session's `AVCapturePhotoOutput` for a full-quality still at the same time; a camera that doesn't answer within a few seconds falls back to its latest video frame, so one slow webcam never holds up the rest. The iPhone arrives through Continuity Camera as just another capture device.

Detection runs on the detection camera's video frames, about ten times a second. The Vision framework finds hand and body joints (`VNDetectHumanHandPoseRequest`, `VNDetectHumanBodyPoseRequest`). A peace sign is two extended fingers with the other two folded. "Holding still" is the average joint movement relative to your body size. Pose recognition is a small set of geometric rules on the 2D skeleton — elbow height, forearm direction, where the wrists are relative to the shoulders and hips, whether the face is visible — which is why it only labels poses it's fairly sure about.

Everything else is native SwiftUI, with no third-party dependencies.

## Building

You need macOS 14 or later and Xcode 16 or later.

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

FlexCam is local-only: no account, no analytics, no network access at all. Camera frames are analyzed in memory on your Mac and thrown away; the only thing ever written to disk is a photo you took, in the folder you chose. Routine call-outs use the speech voices built into macOS.

The only permission FlexCam asks for is the camera. It isn't sandboxed, but it only touches the cameras you switch on and its photo folder.

## License

[GPL 3.0 or later](LICENSE), copyright © 2026 Daan Fenske.
