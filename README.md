# YAHAYA VIDEO EDITOR

A mobile-first video editing app by YAHAYA GRAPHICS.

## Product direction

Build an original video editor for Android first, with a path toward iOS and web. The app will have its own identity and implementation; it will not copy proprietary CapCut or Adobe assets, code, or interface designs.

## Core goals

- Multi-track timeline for video, images, text, and audio
- Trim, split, reorder, merge, and layer clips
- Titles, transitions, filters, and adjustable color controls
- Audio levels, music, sound effects, and voice-over
- HD export with clear quality and file-size choices
- Hausa-friendly captions and editing workflows as the product matures
- On-device editing wherever practical, to reduce data costs and support offline work

## Development approach

1. Android MVP: project creation, media import, timeline, basic clip editing, preview, and export.
2. Editing tools: text, audio tracks, transitions, filters, and color adjustments.
3. Advanced tools: keyframes, speed controls, masks, chroma key, and richer audio controls.
4. AI features: captions, voice tools, and background removal, added only when reliable and affordable.

## Principles

- Mobile-first and beginner-friendly
- Navy blue, orange, and white are the proposed brand colors
- No compulsory subscription or forced watermark as product goals
- Keep basic editing on-device where possible
- Be transparent about any future costs for hosting, storage, AI services, and app-store publishing

## Current implementation

- Flutter Android app scaffold with video import and preview.
- Basic playback timeline, trim start/end markers, and preview speed control.
- Android Media3 Transformer bridge added for MP4 trimming export.
- GitHub Actions workflow prepares the Android native bridge and builds a release APK artifact.

## Verification status

The export implementation is committed, but a successful Android build and on-device export test are still required before calling this feature verified. The first milestone is a working Android MVP, not a full professional editor in one step.
