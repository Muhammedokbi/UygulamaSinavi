package com.mentalityfit.mentality_fit;

/** Kameranın NV21 karesini, saat yönünde döndürerek ARGB piksellere çevirir. */
final class Nv21 {
    private Nv21() {}

    /** out en az width*height uzunluğunda olmalı. rotation: 0, 90, 180 ya da 270. */
    static void toArgb(byte[] in, int width, int height, int stride, int rotation, int[] out) {
        final int uv = stride * height;
        for (int y = 0; y < height; y++) {
            // Bu satırın çıktıdaki ilk pikseli ve sağa gidildikçe atlanacak adım.
            final int start, step;
            switch (rotation) {
                case 90: start = height - 1 - y; step = height; break;
                case 180: start = width * height - 1 - y * width; step = -1; break;
                case 270: start = (width - 1) * height + y; step = -height; break;
                default: start = y * width; step = 1;
            }
            final int row = y * stride, uvRow = uv + (y >> 1) * stride;
            int o = start, ruv = 0, guv = 0, buv = 0;
            for (int x = 0; x < width; x++) {
                if ((x & 1) == 0) {
                    final int v = (in[uvRow + x] & 0xff) - 128;
                    final int u = (in[uvRow + x + 1] & 0xff) - 128;
                    ruv = 1436 * v;
                    guv = -352 * u - 731 * v;
                    buv = 1815 * u;
                }
                final int l = (in[row + x] & 0xff) << 10;
                out[o] = 0xff000000 | clamp(l + ruv) << 16 | clamp(l + guv) << 8 | clamp(l + buv);
                o += step;
            }
        }
    }

    private static int clamp(int v) {
        v >>= 10;
        return v < 0 ? 0 : Math.min(v, 255);
    }
}
