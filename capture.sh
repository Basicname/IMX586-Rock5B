#!/bin/bash
# IMX586 4K + ISP capture script for Rock 5B
set -e

# Align pipeline
sudo media-ctl -d /dev/media0 --set-v4l2 '"m00_b_imx586 3-0010":0[fmt:SRGGB10_1X10/4000x3000]'
sudo media-ctl -d /dev/media0 --set-v4l2 '"rockchip-csi2-dphy0":0[fmt:SRGGB10_1X10/4000x3000]'
sudo media-ctl -d /dev/media0 --set-v4l2 '"rockchip-mipi-csi2":0[fmt:SRGGB10_1X10/4000x3000]'
sudo media-ctl -d /dev/media1 --set-v4l2 '"rkcif-mipi-lvds2":0[fmt:SRGGB10_1X10/4000x3000]'
sudo media-ctl -d /dev/media1 --set-v4l2 '"rkisp-isp-subdev":0[fmt:SRGGB10_1X10/4000x3000]'
sudo media-ctl -d /dev/media1 --set-v4l2 '"rkisp-isp-subdev":0[crop:(0,0)/4000x3000]'
sudo media-ctl -d /dev/media1 --set-v4l2 '"rkisp-isp-subdev":2[fmt:YUYV8_2X8/4000x3000]'
sudo media-ctl -d /dev/media1 --set-v4l2 '"rkisp-isp-subdev":2[crop:(0,0)/4000x3000]'
sudo v4l2-ctl -d /dev/video11 --set-selection target=crop,left=0,top=0,width=4000,height=3000

# Start 3A server
sudo pkill -9 rkaiq_3A_server 2>/dev/null || true
sleep 1
sudo /usr/bin/rkaiq_3A_server &
sleep 3

# Capture NV12 (skip-30 frames for AE/AWB convergence)
OUT="${1:-/tmp/capture.nv12}"
sudo v4l2-ctl -d /dev/video11 \
  --set-fmt-video=width=4000,height=3000,pixelformat=NV12 \
  --stream-mmap=8 --stream-skip=60 --stream-count=4 \
  --stream-to="$OUT"

echo "Captured: $OUT ($(stat -c%s "$OUT") bytes)"
echo "Frames: $(($(stat -c%s "$OUT") / 18000000))"
