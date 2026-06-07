#!/bin/bash
# Live preview from /dev/video11 (ISP mainpath, 4000x3000 NV12 MPLANE).
# ffplay/cv2 don't handle V4L2 multiplanar — use gstreamer.

set -e

# 1. Align pipeline
sudo media-ctl -d /dev/media0 --set-v4l2 '"m00_b_imx586 3-0010":0[fmt:SRGGB10_1X10/4000x3000]' 2>/dev/null
sudo media-ctl -d /dev/media1 --set-v4l2 '"rkcif-mipi-lvds2":0[fmt:SRGGB10_1X10/4000x3000]' 2>/dev/null
sudo media-ctl -d /dev/media1 --set-v4l2 '"rkisp-isp-subdev":0[fmt:SRGGB10_1X10/4000x3000]' 2>/dev/null
sudo media-ctl -d /dev/media1 --set-v4l2 '"rkisp-isp-subdev":0[crop:(0,0)/4000x3000]' 2>/dev/null
sudo media-ctl -d /dev/media1 --set-v4l2 '"rkisp-isp-subdev":2[fmt:YUYV8_2X8/4000x3000]' 2>/dev/null
sudo media-ctl -d /dev/media1 --set-v4l2 '"rkisp-isp-subdev":2[crop:(0,0)/4000x3000]' 2>/dev/null
sudo v4l2-ctl -d /dev/video11 --set-selection target=crop,left=0,top=0,width=4000,height=3000 2>/dev/null

# 2. Start 3A if not running
if ! pgrep -f rkaiq_3A_server > /dev/null; then
    sudo /usr/bin/rkaiq_3A_server > /dev/null 2>&1 &
    sleep 3
fi

# 3. Live preview — downscaled to 1280x960 for the display
# Use /usr/bin/gst-launch-1.0 (not conda's) — has v4l2src plugin
exec sudo /usr/bin/gst-launch-1.0 v4l2src device=/dev/video11 ! \
  'video/x-raw,format=NV12,width=4000,height=3000,framerate=30/1' ! \
  videoconvert ! videoscale ! 'video/x-raw,width=1280,height=960' ! \
  autovideosink sync=false
