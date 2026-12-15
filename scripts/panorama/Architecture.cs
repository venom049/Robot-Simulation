using static System.MathF;
using V = System.Numerics.Vector3;
partial class Medina
{
    static V origin, ex = V.UnitX, ey = V.UnitY;
    static readonly V ez = V.UnitZ;
    static V P(float x, float y, float z) => origin + x * ex + y * ey + ez * z;
    static void Set(float x = 0, float y = 0, float z = 0, float yaw = 0)
    {
        origin = new(x, y, z); ex = new(Cos(yaw), Sin(yaw), 0); ey = new(-Sin(yaw), Cos(yaw), 0);
    }
    static void Box(float x, float y, float z, float w, float d, float h, V c, int m = 0)
    {
        var a = P(x, y, z); var i = ex * w; var j = ey * d; var k = ez * h;
        Quad(a + j, a + i + j, a + i + j + k, a + j + k, c, m); Quad(a, a + k, a + i + k, a + i, c, m);
        Quad(a, a + j, a + j + k, a + k, c, m); Quad(a + i, a + i + k, a + i + j + k, a + i + j, c, m);
        Quad(a + k, a + i + k, a + i + j + k, a + j + k, c, m);
    }
    static void Rod(V a, V b, float r, V c, int sides = 7, float end = 0)
    {
        if (end == 0) end = r;
        var n = V.Normalize(b - a);
        var u = V.Normalize(V.Cross(n, Abs(n.Z) > .96f ? ex : ez)); var v = V.Cross(n, u); var t = u;
        for (int j = 1; j <= sides; j++)
        {
            float phi = 2 * PI * j / sides; var s = u * Cos(phi) + v * Sin(phi);
            Quad(a + t * r, b + t * end, b + s * end, a + s * r, c, 3); Face(b, b + t * end, b + s * end, c); t = s;
        }
    }
    static void Wire(V a, V b, float sag, float r)
    {
        var p = a;
        for (int i = 1; i <= 40; i++)
        {
            float t = i / 40f; var q = V.Lerp(a, b, t) - ez * 4 * sag * t * (1 - t);
            Rod(p, q, r, C(0x493f35), 5); p = q;
        }
    }
    static V sand = C(0xD3A672), limestone = C(0xecd7b3), iron = C(0x3c4549), white = C(0xf1e9d5), blue = C(0x47778b), timber = C(0x926d48);
    static void Door(float x, float w, float h, float z = 0, bool large = true)
    {
        float r = w / 2; float t = r * .19f; float k = x + r;
        V paint = large ? Pick(0x417084, 0x37677B, 0x597C86) : iron;
        V arch(float a, float rr, float d) => P(k + Cos(a) * rr, d, z + h + rr * Sin(a));
        int count = large ? 19 : 13;
        for (int i = 0; i < count; i++)
        {
            float a = i * PI / count, b = (i + 1) * PI / count;
            Face(P(k, 2, h + z - 1), arch(a, r, 2), arch(b, r, 2), iron);
            var stone = limestone * R(.82f, 1.02f);
            Quad(arch(a, r, 27), arch(a, r + t, 27), arch(b - .005f, r + t, 27), arch(b - .005f, r, 27), stone, 1);
            Quad(arch(a, r, 27), arch(a, r, 2), arch(b, r, 2), arch(b, r, 27), stone * .76f, 3);
            Quad(arch(a, r + t, 27), arch(a, r + t, 0), arch(b, r + t, 0), arch(b, r + t, 27), stone, 1);
        }
        for (int j = 0; j < 2; j++)
        {
            int n = (int)(h / t); for (int i = 0; i < n; i++) Box(x - t + j * (w + t), 0, z + i * h / n, t, 27, h / n - .9f, limestone * R(.86f, 1.03f), 1);
            if (large) Box(x - t - 8 + j * (w + t), 0, h - 10, t + 16, 36, 13, limestone);
        }
        Box(x, 0, z, w, 3, h, iron);
        if (!large) return;
        for (int i = 0; i < 20; i++)
        {
            float u = (i + .5f) * w / 20 - r;
            Box(x + i * w / 20, 2, z, w / 20 - 1, 5, h + Sqrt(r * r - u * u) - 2, paint * R(.84f, 1.13f), 2);
        }
        for (int j = 0; j < 2; j++)
        {
            float e = x + j * r;
            Box(e + 2, 6, z, r * .06f, 5, h + .14f * r, paint * .8f, 2); Box(e + r - 11, 6, z, 9, 6, h + .15f * r, paint, 2);
            foreach (float zz in new[] { .17f, .64f, 1.03f })
            {
                Box(e + 3, 9, z + h * zz, r - 6, 6, 10, iron * .82f);
                for (int n = 1; n <= 6; n++) Rod(P(e + r * n / 7, 15, z + h * zz + 5), P(e + r * n / 7, 19, z + h * zz + 5), 2.7f, timber);
            }
            float cx = k + (j == 0 ? -16 : 16);
            Box(cx - 7, 11, z + h * .47f, 14, 4, 29, iron);
            for (int m = 0; m < 12; m++)
            {
                float a = PI * m / 6, b = a + PI / 6;
                Rod(P(cx + 8 * Cos(a), 19, z + h * .5f + 9 * Sin(a)), P(cx + 8 * Cos(b), 19, z + h * .5f + 9 * Sin(b)), 2, C(0xb18958));
            }
        }
    }
    static void Window(float x, float z, float w, float h, bool shutters, bool bars = false)
    {
        Box(x - 7, 0, z - 8, w + 14, 8, h + 16, limestone, 1);
        Box(x, 7, z, w, 3, h, C(0x303e44)); Box(x - 11, 0, z - 12, w + 22, 23, 9, limestone);
        Box(x - 8, 7, z + h, w + 16, 15, 7, white * .94f);
        var p = Pick(0x537e8e, 0x43677a, 0x8fa3a1);
        if (shutters)
        {
            for (int s = 0; s < 2; s++)
            {
                float x0 = x + (s == 0 ? -.43f : 1) * w;
                Box(x0, 8, z, w * .43f, 7, h, p * .75f, 2);
                for (float l = 6; l < h - 6; l += 7) Box(x0 + 3, 14, z + l, w * .43f - 6, 3, 5, p, 2);
            }
        }
        Box(x + w * .48f, 9, z, 4, 4, h, p); Box(x, 9, z + h * .65f, w, 5, 4, p);
        if (bars) for (int i = 0; i < 6; i++) Box(x + w * (i + .5f) / 6, 12, z, 2, 4, h, iron);
    }
    static void Aircon(float x, float z)
    {
        Box(x, 0, z, 85, 35, 56, C(0xBEB7A3));
        Box(x + 3, 34, z + 4, 45, 3, 48, iron);
        for (int j = 0; j < 12; j++) Box(x + 3, 37, z + 5 + j * 4, 45, 2, 2, C(0x999589));
        Box(x + 55, 36, z + 34, 22, 2, 8, blue);
        Rod(P(x + 76, 4, z), P(x + 76, 4, z - 78), 2.4f, iron);
    }
    static void Balcony(float x, float z, float w)
    {
        Box(x, 0, z, w, 59, 15, limestone, 1); Box(x, 48, z + 76, w, 6, 5, blue); Box(x, 51, z + 29, w, 3, 3, blue);
        for (float i = 4; i < w; i += 10) Box(x + i, 49, z + 14, 3, 4, 64, blue);
        for (float i = 0; i < w; i += w - 5) Box(x + i, 0, z + 76, 5, 54, 5, blue);
    }
    static void Roof(float w, float h, bool signal)
    {
        Box(-8, -105, h - 12, w + 16, 119, 12, limestone, 1);
        Box(4, -36, h, w - 8, 24, 25, sand, 1);
        Box(-1, -40, h + 25, w + 2, 34, 6, limestone, 1);
        if (signal)
        {
            float k = R(.16f, .8f) * w, hh = R(131, 260);
            Rod(P(k, -58, h), P(k, -58, h + hh), 2, iron);
            foreach (float y in new[] { hh * .8f, hh - 15 })
            {
                Rod(P(k - 45, -58, h + y), P(k + 45, -58, h + y), 1.6f, iron);
                for (int i = -3; i <= 3; i++) Rod(P(k + i * 13, -68, h + y - 5), P(k + i * 13, -48, h + y + 5), 1.5f, iron);
            }
        }
        if (Chance(.75f))
        {
            var p = P(w * .23f, -95, h + 68);
            Rod(p - ez * 68, p, 4, iron); Rod(p, p + ey * 10 + ez * 5, 40, white * .85f, 26, 38);
            Rod(p, p + ey * 38 + ex * 14, 1.5f, iron);
        }
        else
        {
            var k = P(w * .7f, -100, h);
            Rod(k, k + ez * 122, 52, C(0xa99b7e), 18);
            foreach (float d in new[] { 15, 42, 89, 117 }) Rod(k + d * ez, k + (d + 5) * ez, 54, iron, 18);
        }
    }
    static void Mark(float x, float z, float size, bool rev = false)
    {
        var ink = C(0xa6452d); float u = rev ? -size : size;
        V M(float a, float b) => P(x + u * a, 6, z + size * b);
        void stroke(float a, float b, float c, float d) => Rod(M(a, b), M(c, d), size * .047f, ink, 5);
        stroke(0, 0, 0, .62f); stroke(.29f, 0, .29f, .62f); stroke(0, 0, .29f, 0); stroke(0, .62f, .29f, .62f); stroke(.55f, 0, .55f, .62f);
        stroke(-.04f, -.24f, .68f, -.24f); stroke(.68f, -.24f, .5f, -.09f); stroke(.68f, -.24f, .5f, -.39f);
    }
}
