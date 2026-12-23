// Рисователь треугольников для быстрых картинок: глубина, текстура, краска, рамка у коробок. Собирает stage.py.
#include <math.h>

// scr: n*3*3 (x, y, глубина); uv: n*3*2; kind: 0 текстура, 1 краска, 2 грань коробки (uv в стадах, face — её размер)
void raster(int n, const float *scr, const float *uv, const unsigned char *kind, const float *paint, const float *shade,
            const float *face, const unsigned char *tex, int tw, int th, int size, float *z, float *img) {
  for (int i = 0; i < n; i++) {
    const float *p = scr + i * 9, *t = uv + i * 6;
    if (p[2] < 0.5f || p[5] < 0.5f || p[8] < 0.5f) continue;
    float area = (p[3] - p[0]) * (p[7] - p[1]) - (p[6] - p[0]) * (p[4] - p[1]);
    if (fabsf(area) < 1e-9f) continue;
    int x0 = (int)fmaxf(0, floorf(fminf(p[0], fminf(p[3], p[6]))));
    int x1 = (int)fminf(size - 1, ceilf(fmaxf(p[0], fmaxf(p[3], p[6]))));
    int y0 = (int)fmaxf(0, floorf(fminf(p[1], fminf(p[4], p[7]))));
    int y1 = (int)fminf(size - 1, ceilf(fmaxf(p[1], fmaxf(p[4], p[7]))));
    float ia = 1.0f / area, iz0 = 1 / p[2], iz1 = 1 / p[5], iz2 = 1 / p[8];
    for (int y = y0; y <= y1; y++)
      for (int x = x0; x <= x1; x++) {
        float px = x + 0.5f, py = y + 0.5f;
        float a = ((p[3] - px) * (p[7] - py) - (p[6] - px) * (p[4] - py)) * ia;
        float b = ((p[6] - px) * (p[1] - py) - (p[0] - px) * (p[7] - py)) * ia;
        float c = 1 - a - b;
        if (a < 0 || b < 0 || c < 0) continue;
        float d = 1 / (a * iz0 + b * iz1 + c * iz2);
        int at = y * size + x;
        if (d >= z[at]) continue;
        z[at] = d;
        if (!img) continue;
        float u = (a * t[0] * iz0 + b * t[2] * iz1 + c * t[4] * iz2) * d;
        float v = (a * t[1] * iz0 + b * t[3] * iz1 + c * t[5] * iz2) * d;
        float *o = img + at * 3, s = shade[i];
        const float *q = paint + i * 3;
        if (kind[i] == 0) {
          int tx = (int)((u - floorf(u)) * tw), ty = (int)((v - floorf(v)) * th);
          const unsigned char *k = tex + ((ty % th) * tw + tx % tw) * 3;
          o[0] = k[0] * s, o[1] = k[1] * s, o[2] = k[2] * s;
        } else {
          const float *f = face + i * 2;
          int edge = kind[i] == 2 && (u < 0.09f || v < 0.09f || u > f[0] - 0.09f || v > f[1] - 0.09f);
          o[0] = edge ? 14 : q[0] * s, o[1] = edge ? 11 : q[1] * s, o[2] = edge ? 16 : q[2] * s;
        }
      }
  }
}
