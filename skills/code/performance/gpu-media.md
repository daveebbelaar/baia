# GPU and media recipes

For apps that capture, decode, process, or encode video, audio, or large
images on the iPhone. Each recipe: symptom, cause, fix. Measure every one
on a device: the simulator has no camera, and its GPU timing is the Mac's.

## Contents

- Rules
- Camera capture
- Zero-copy GPU input
- Keep the GPU off the capture queue
- Writing video
- Bounded caches and pools
- Threads and autorelease
- Playback
- Overlays and filters
- Heat
- SwiftUI next to a media engine
- AVFoundation lifetimes
- Measuring media work

## Rules

- One stage per queue: capture, process, encode. Each hands off to the
  next and never waits on it.
- Pixels stay on the GPU. `CVPixelBuffer` and `IOSurface` pass between
  AVFoundation, VideoToolbox, Core Image, and Metal without a copy.
- Every new fast path gets an on-off switch (a launch argument read in
  `App/AppConfig.swift`), so you can compare and fall back.
- Prove the output is the same: hashes of frames or files, before and
  after.

## Camera capture

**Symptom:** the camera screen opens late, or the UI freezes when it opens.
**Cause:** session setup and `startRunning()` on the main thread. Both
block.
**Fix:** one serial session queue owns the `AVCaptureSession`: configure,
start, and stop on it. The screen shows a placeholder until the preview
layer has frames.

- `captureOutput(_:didOutput:from:)` only hands the buffer on. Holding
  sample buffers starves the capture pool, and the camera drops frames.
  `captureOutput(_:didDrop:from:)` tells you when and why.
- `AVCaptureVideoDataOutput.alwaysDiscardsLateVideoFrames` is `true` by
  default: right for analysis, where only the newest frame matters.

## Zero-copy GPU input

For Metal, wrap the camera buffer as a texture without a copy:

```swift
var cache: CVMetalTextureCache?
CVMetalTextureCacheCreate(nil, nil, device, nil, &cache)    // once
var cvTexture: CVMetalTexture?
CVMetalTextureCacheCreateTextureFromImage(nil, cache!, pixelBuffer, nil,
    .bgra8Unorm, CVPixelBufferGetWidth(pixelBuffer), CVPixelBufferGetHeight(pixelBuffer),
    0, &cvTexture)
let texture = cvTexture.flatMap(CVMetalTextureGetTexture)
```

For Core Image, `CIImage(cvPixelBuffer:)` and one shared `CIContext`, made
once. Never make a `CIContext` per frame.

## Keep the GPU off the capture queue

**Symptom:** the camera drops frames when the GPU is busy.
**Cause:** `makeCommandBuffer` and `commit` block on the capture callback
queue.
**Fix:** a one-slot mailbox. The capture queue only hands off; a GPU queue
does the work and skips when busy.

```swift
lock.lock()
if busy { skipped += 1; lock.unlock(); return }
busy = true; lock.unlock()
gpuQueue.async { encode(pixelBuffer) }   // the completion handler clears busy
```

## Writing video

- Live capture into `AVAssetWriter`: set `expectsMediaDataInRealTime = true`
  on each input.
- When `isReadyForMoreMediaData` is false, queue the frame in a capped FIFO
  per track and drain it on the writer queue. Count every frame you drop at
  the cap.
- Give the encoder buffers from its own adaptor pool
  (`AVAssetWriterInputPixelBufferAdaptor.pixelBufferPool`), so capture gets
  its buffers back.

## Bounded caches and pools

**Symptom:** memory climbs during a long session until the app is killed.
**Cause:** a texture or image cached per item with no limit. A phone's
memory limit is a fraction of a Mac's.
**Fix:** evict textures unused for N frames, put an LRU cap on images, and
call `CVMetalTextureCacheFlush` regularly. Check that rebuilt textures are
pixel-identical.

## Threads and autorelease

Long-running media loops on a plain `Thread` need an autorelease pool per
frame, or memory grows: `while autoreleasepool(invoking: { step() }) {}`.

## Playback

- `AVPlayer` with `VideoPlayer` or an `AVPlayerLayer` covers most apps.
- In a scrolling feed, keep one or two players and move them between rows.
  Do not make one player per row.
- Present custom frames from a `CADisplayLink`, and keep a few frames ready
  ahead.

## Overlays and filters

- Prepare overlays for the next frames on worker threads while the current
  frame renders.
- Blend only the rectangle that has content.
- A large Gaussian blur is expensive. A radial gradient fill often gives
  the same look for far less.
- Exact colors in Core Image: `CIContext(options: [.workingColorSpace: NSNull(),
  .outputColorSpace: NSNull(), .cacheIntermediates: false,
  .workingFormat: CIFormat.RGBAf])`.

## Heat

**Symptom:** frame rate falls after a few minutes of camera or video work.
**Cause:** the phone gets warm and slows down.
**Fix:** observe `ProcessInfo.thermalStateDidChangeNotification`. At
`.serious`, lower the capture frame rate (`activeVideoMinFrameDuration` on
the `AVCaptureDevice`) or the processing resolution. At `.critical`, stop
optional work.

## SwiftUI next to a media engine

- A per-frame value on a model that many views observe re-renders all of
  them every frame. Move it to its own small object (see the
  `improve-architecture` skill, architecture.md).
- Meters and scopes: set `CALayer.contents` inside one `CATransaction`.
  Keep static parts as constant views. Refresh text at 2 Hz.
- Never build a publisher inside `body` and pass it to `.onReceive`. It
  resubscribes forever.

## AVFoundation lifetimes

- Keep every `AVURLAsset` that went into an `AVMutableComposition` alive,
  or playback and export fail.
- Thumbnails from video: `try await generator.image(at:)` on
  `AVAssetImageGenerator`. Never block the main thread with a semaphore
  while you wait for one.

## Measuring media work

- A benchmark mode behind a launch argument that processes N frames and
  logs counters: drops, timestamp gaps, max queue depth, fallbacks, ms per
  stage. Run it from a UI test or `xcrun devicectl device process launch`.
- Read memory inside the process with
  `task_info(TASK_VM_INFO).phys_footprint`, the number the memory limit
  counts.
- Release builds only, on a device, starting with the phone cool. Write
  down the device model and iOS version next to every number.
