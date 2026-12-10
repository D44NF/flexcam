# FlexCam

A posing booth for bodybuilders on the Mac. FlexCam shows every connected camera side by side (the built-in camera, USB webcams, and your iPhone through Continuity Camera) and fires all of them at the same moment, so a single pose gives you every angle.

## Modes

| Mode | What it does |
|---|---|
| Instant | Shoots every active camera right away. |
| Timer | Counts down 3 to 15 seconds so you can walk back and hit the pose. |
| Routine | Calls out each pose like a judge (bodybuilding mandatories, Classic Physique, or a progress check-in), counts down, and shoots. Files are named after the pose. |
| Hand sign | Show a peace sign to the detection camera to start the countdown. |
| Flex & hold | Hit a pose and hold it still to trigger the shot. Move into a new pose for the next one. Recognized poses (double biceps, lat spreads, side chest, abs and thighs, most muscular, relaxed) are used as the file name. |

Space presses the shutter, Esc stops whatever is running, and ⌘1 to ⌘5 switch modes. The camera marked "Detection" in the sidebar is the one that watches for hand signs and poses.

Photos are saved as JPEG to `~/Pictures/FlexCam/<date>/`. You can change the folder in the sidebar.

## Build

Requires macOS 14 or later and Xcode.

```sh
./build.sh          # builds build/FlexCam.app
./build.sh --run    # builds and opens it
swift test          # pose classifier tests
```

`build.sh` signs with your Apple Development identity when one is installed, so the camera permission survives rebuilds. Set `SIGN_IDENTITY` to use a different identity.

## iPhone

The iPhone shows up automatically when it's near the Mac, signed in to the same Apple Account, and has Wi-Fi and Bluetooth on. It's off by default because opening it switches the phone into webcam mode. Turn it on in the sidebar when you want it.
