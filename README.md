# IMX586 on Radxa Rock 5B — 4K + ISP Pipeline

Drives a Sony IMX586 sensor module on a Radxa Rock 5B (RK3588) through the full RKISP30 online pipeline (CIF → sditf → ISP → mainpath), producing 4000×3000 NV12 at 30 fps with hardware 3A.

The userland reference toolchain — `media-ctl`, `v4l2-ctl`, `rkaiq_3A_server` — is unchanged. What was needed was a kernel module port, a DTS overlay that wires the online ISP path, and an iqfile patch so the LSC profile lookup matches the captured resolution.

The matching hardware (carrier board + cable) is open-source too: https://oshwhub.com/basicname/imx586_rock5b

Tested on Linux 6.1.84 and Radxa OS.

## What's in here

| File | Purpose |
|---|---|
| `imx586.c` | Sensor driver, ported from the 240fps reference driver to Linux 6.1 V4L2 subdev API. |
| `imx586-rock5b.dts` | Device-tree overlay for Rock 5B: i2c3 @ `0x10`, `csi2_dphy0`, declares `link-frequencies` (400 / 625 / 1250 MHz), enables `rkcif_mipi_lvds2_sditf`, `rkcif_mmu`, `isp0_mmu`, `rkisp0`, `rkisp0_vir0`. |
| `imx586-rock5b.dtbo` | Compiled overlay. |
| `imx586_CMK-OT2022-whz_IR0147-50IRC-8M-whz.json` | rkaiq iqfile, ISP30 schema. Patched: LSC profile names rewritten so `CamCalibDbGetLscProfileByName` resolves at 4000×3000; WB switched to manual; `mwbGain` tuned to a neutral set. |
| `capture.sh` | Aligns every pad fmt, starts 3A, captures NV12 into a file. |
| `nv12_to_jpg.py` | Decodes one NV12 frame to JPEG. No software AWB — color is all done by hardware. |
| `preview.sh` | Live preview through gstreamer (downscaled to 1280×960). |

## Install

- Drop `imx586.c` into your kernel's `drivers/media/i2c/` and rebuild — the standard `CONFIG_VIDEO_IMX586=y` does the rest.
- Drop `imx586-rock5b.dtbo` into wherever your bootloader picks up overlays, and reference it from the boot config.
- Drop the iqfile into `/etc/iqfiles/`.
- Reboot.

## Capture

```bash
./capture.sh /tmp/scene.nv12
./nv12_to_jpg.py /tmp/scene.nv12 /tmp/scene.jpg
```

The capture script aligns every subdev pad to `SRGGB10/4000x3000`, sets the ISP output pad to `YUYV/4000x3000`, brings up `rkaiq_3A_server`, then dequeues 4 frames after a 60-frame settle.

## Live preview

```bash
./preview.sh
```

`/dev/video11` is V4L2 **multiplanar** (NV12 MPLANE). `ffplay` and `cv2.VideoCapture` both fail on it because their V4L2 backends don't handle multiplanar buffers. Use `gstreamer` (must be the system one at `/usr/bin/gst-launch-1.0`, not e.g. conda's, which is missing `v4l2src`):

```bash
sudo /usr/bin/gst-launch-1.0 v4l2src device=/dev/video11 ! \
  video/x-raw,format=NV12,width=4000,height=3000,framerate=30/1 ! \
  videoconvert ! videoscale ! video/x-raw,width=1280,height=960 ! \
  autovideosink sync=false
```

If you want OpenCV, pipe through gstreamer to a BGR appsink:

```python
cap = cv2.VideoCapture(
    'v4l2src device=/dev/video11 ! '
    'video/x-raw,format=NV12,width=4000,height=3000,framerate=30/1 ! '
    'videoconvert ! video/x-raw,format=BGR ! appsink',
    cv2.CAP_GSTREAMER)
```

## Pipeline at runtime

```
imx586 (sensor)
  ↓  MIPI CSI-2, 4 lanes @ 800 Mbps  (data_rate_mbps 800 in dmesg)
csi2-dphy0
  ↓
rockchip-mipi-csi2
  ↓
rkcif-mipi-lvds2  (CIF)
  ↓  sditf bridge  ← enabled by this overlay
rkisp-isp-subdev  (ISP30 @ 500 MHz)
  ↓
rkisp_mainpath → /dev/video11  (NV12, 4000×3000, 18 MB/frame, 30 fps)
                ↑
                rkaiq_3A_server  ←→  /dev/video18 stats, /dev/video19 params
```

## License

GPL-3.0
