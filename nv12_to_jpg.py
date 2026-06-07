#!/usr/bin/env python3
"""Convert NV12 (4000x3000) from ISP mainpath to JPEG. No software AWB — all done by hardware."""
import sys
import numpy as np
import cv2

W, H = 4000, 3000
FS = W * H * 3 // 2

src = sys.argv[1] if len(sys.argv) > 1 else '/tmp/capture.nv12'
dst = sys.argv[2] if len(sys.argv) > 2 else '/tmp/capture.jpg'
frame_idx = int(sys.argv[3]) if len(sys.argv) > 3 else -1  # default: last frame

with open(src, 'rb') as f:
    data = f.read()
n = len(data) // FS
if frame_idx < 0:
    frame_idx = n - 1

buf = np.frombuffer(data[frame_idx*FS:(frame_idx+1)*FS], dtype=np.uint8)
yuv = buf.reshape(H * 3 // 2, W)
rgb = cv2.cvtColor(yuv, cv2.COLOR_YUV2BGR_NV12)
cv2.imwrite(dst, rgb, [cv2.IMWRITE_JPEG_QUALITY, 92])
print(f"Saved: {dst} ({rgb.shape}), BGR mean=({rgb[:,:,0].mean():.0f},{rgb[:,:,1].mean():.0f},{rgb[:,:,2].mean():.0f})")
