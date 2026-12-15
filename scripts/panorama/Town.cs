using static System.MathF;
using V = System.Numerics.Vector3;
partial class Medina
{
    static void Tower(float x, float y, float h, float w)
    {
        Set(x, y, 0, -.14f);
        Box(0, -w, 0, w, w, h, sand, 1);
        Box(-8, -w - 8, h - 21, w + 16, w + 16, 25, limestone, 1);
        Box(-9, -w - 9, h - 52, w + 18, w + 18, 8, timber);
        for (float k = 0; k < w - 10; k += w / 7) Box(k, -39, h, 21, 39, 29, sand, 1);
        for (int i = 0; i < 3; i++)
        {
            Door(w * (.09f + .3f * i), w * .205f, w * .35f, h - w * .94f, false);
            Box(w * (.12f + .3f * i), 1, h - w * 1.7f, 22, 3, 80, iron);
        }
        for (int i = 0; i < 9; i++) Box(i * w / 9, -8, h - 79, 8, 36, 8, timber, 2);
    }
    static void House(float x, float y, float w, float h, float yaw, int type)
    {
        Set(x, y, 0, yaw);
        V stucco = type == 1 ? C(0xe3c69e) : type == 2 ? C(0xc89863) : Pick(0xe7dcc7, 0xf3ebd6, 0xd7b07e, 0xebcfaa);
        Box(0, -316, 0, w, 316, h, stucco, 1);
        Roof(w, h, type != 2);
        Box(0, 0, 0, w, 5, 42, stucco * .76f, 1);
        if (type == 1 || type == 2)
        {
            float dw = Min(283, w * .56f);
            Door(w * .48f - dw * .5f, dw, 222);
            if (w > 555) Mark(w * .81f, 172, 85);
            for (float j = 38; j < w - 15; j += 38) Box(j, 2, 423, 15, 4, 31, timber * .68f);
            Box(-10, 0, 468, w + 20, 24, 13, limestone, 1);
            if (h > 623)
            {
                for (int i = 0; i < 4; i++) Door(w * (i + .32f) / 4, 65, 86, 503, false);
            }
        }
        else if (type == 3)
        {
            for (int j = 0; j < 2; j++)
            {
                float u = 45 + j * w * .47f;
                Box(u, 0, 0, w * .39f, 9, 310, iron);
                for (int i = 0; i < 30; i++) Box(u + 6, 9, 5 + i * 10, w * .39f - 12, 8, 8, blue * .91f);
                for (int i = 0; i < 5; i++) Box(u + i * w * .078f, 1, 370, w * .071f, 13, 93, C(0x476272));
            }
            Box(0, 1, 315, w, 84, 14, C(0x888878));
            Box(10, 1, 480, w - 20, 15, 17, white, 3);
        }
        else
        {
            int n = (int)(w / 180); float span = w / n;
            for (int j = 0; j < n; j++)
            {
                float cx = span * (j + .5f);
                if (j == 0) Door(cx - 54, 108, 163);
                else Window(cx - 45, 112, 90, 131, true, true);
                if (h >= 482) Window(cx - 40, 339, 80, 110, Chance(.62f));
                if (h > 743) Window(cx - 39, 595, 78, 115, true);
            }
            if (h >= 482) Balcony(22, 313, w * .49f);
            Aircon(w - 107, 262);
            if (h > 650) Box(1, 0, 528, w - 2, 14, 13, white, 1);
            if (Chance(.85f))
            {
                float aw = w * .56f;
                for (int j = 0; j < 20; j++)
                {
                    var a = P(w - aw + j * aw / 20, 0, 289); var m = ex * (aw / 20 + .3f); var d = ey * 86 - ez * 33;
                    var col = j % 2 == 0 ? blue : limestone;
                    Quad(a, a + m, a + d + m, a + d, col, 3); Quad(a + d, a + d + m, a + d + m - ez * 13, a + d - ez * 13, col, 3);
                }
            }
        }
        Rod(P(w - 15, 11, 0), P(w - 15, 11, h), 5, C(0x908675));
        for (int i = 0; i < h; i += 116) Rod(P(w - 15, 11, i), P(w - 15, 11, i + 7), 7, iron);
        if (type == 2) for (int j = 0; j < w - 20; j += 56) Box(j, -23, h + 29, 28, 29, 46, stucco, 1);
    }
    static void Town()
    {
        for (int x = 0; x < W; x += 370)
        {
            Set(x, -413, 0, R(-.36f, .36f)); float height = R(360, 750); if (x > 0 && x < 1450) height *= .30f;
            var color = Pick(0xe6cb9d, 0xe8dec7, 0xbe895e);
            Box(0, -200, 0, 420, 200, height, color, 1); Roof(420, height, Chance(.32f));
            for (int j = 0; j < 5; j++) Box(36 + j * 77, 0, height - 154, 31, 8, 81, iron);
        }
        Tower(1512, -337, 947, 273); Tower(4570, -332, 894, 259); Tower(7260, -293, 815, 271);
        House(-80, 81, 680, 580, .12f, 2);
        House(658, -175, 385, 289, -.19f, 0);
        House(1250, -58, 420, 503, .27f, 1);
        House(1800, 258, 550, 790, -.33f, 0);
        House(2402, 113, 702, 556, .15f, 3);
        House(3240, 200, 620, 709, -.35f, 1);
        House(3893, -158, 360, 808, .27f, 0);
        House(4385, 20, 705, 525, .21f, 2);
        House(5222, 110, 460, 550, -.21f, 0);
        House(5764, 74, 720, 780, .15f, 0);
        House(6461, 193, 565, 551, -.24f, 3);
        House(7106, -52, 496, 666, .05f, 2);
        House(7658, -25, 373, 557, -.17f, 0);
        Set();
        float[] pos = { -66, 1930, 3520, 6040, 7650, W - 66 }, heightAt = { 964, 828, 948, 884, 860, 964 };
        for (int j = 0; j < 5; j++)
        {
            float x = pos[j], h = heightAt[j];
            Rod(P(x, 295, -60), P(x, 295, h), 11, timber, 12, 8);
            for (int k = 0; k < 2; k++)
            {
                var a = P(x, 295, h - 61 * k - 30); Rod(a - ex * 66, a + ex * 66, 5, timber);
                for (int i = -1; i <= 1; i += 2) Rod(a + ex * i * 49, a + ex * i * 49 + ez * 18, 5, iron);
                Wire(a + ex * 49 + ez * 16, P(pos[j + 1] - 49, 295, heightAt[j + 1] - 61 * k - 14), Min((pos[j + 1] - x) * .14f, 165f) + k * 12, 1.48f);
            }
        }
    }
    static void Distance()
    {
        for (int j = 0; j < 3; j++)
        {
            for (float x = 0; x < W;)
            {
                float w = R(110, 310), h = R(350, 592) - j * 46;
                Set(x, -460 + j * 204, 0, R(-.32f, .32f));
                var c = Pick(0xc4a583, 0xede4cf, 0xe3c390, 0xb9ada1);
                Box(0, -135, 0, w, 135, h, c, 1); Box(-8, -140, h - 10, w + 16, 155, 12, c, 1);
                if (Chance(.42f)) Box(12, -91, h, w * .43f, 77, 47, c, 1);
                for (float i = 20; i < w - 30; i += 50) for (int l = 1; l <= 2; l++) Box(i, 0, h - l * 80, 17, 5, 39, iron);
                x += w + R(-22, 42);
            }
        }
        foreach (int x in new[] { 720, 3012, 5470, 6960 }) Tower(x, -347, R(690, 815), 120);
    }
    static void Palm(float x, float y, float h, float r)
    {
        Set(x, y); V Trunk(float t) => P(65 * Sin(t * 2.6f), 0, h * t);
        for (int i = 0; i < 68; i++)
            Rod(Trunk(i / 68f), Trunk((i + 1) / 68f), R(21, 25), Pick(0x77522f, 0x937650, 0x997444), 11, 19);
        var root = Trunk(1);
        for (int j = 0; j < 31; j++)
        {
            float a = j * 2.4f, ang = R(.08f, 1.25f);
            var b = ex * Cos(a) + ey * Sin(a); var o = ex * Sin(a) - ey * Cos(a);
            var length = r * R(.76f, 1.2f);
            V Leaf(float t) => root + length * (b * (Cos(ang) * t) + ez * (t * Sin(ang) + .36f * t - .82f * t * t));
            var green = Pick(0x707342, 0x697449, 0x9b9549, 0x496044, 0x87904b);
            for (int n = 1; n <= 57; n++)
            {
                float u = n / 57f; V p = Leaf(u), q = Leaf(u - .018f); Rod(p, q, 2.4f - u * 2, green);
                if (n < 7) continue;
                for (int s = -1; s <= 1; s += 2)
                {
                    float v = R(.57f, 1.08f) * Sin(PI * u) * length * .31f;
                    var tip = p + (o * s * .56f + b * .48f - ez * R(.35f, 1.02f)) * v;
                    var m = (q + tip) * .5f + ez * v * .26f;
                    var color = green * R(.83f, 1.24f);
                    Quad(p, q, m, m + p - q, color, 3); Face(m, m + p - q, tip, color, 3);
                }
            }
        }
    }
    static void Crate(float x, float y, float z, float w, float angle)
    {
        Set(x, y, z, angle);
        Box(0, -w, 0, w, w, w, timber, 2);
        for (int i = 0; i < 8; i++) Box(w * i / 8, 0, 0, w / 8 - 2, 5, w, timber * R(.97f, 1.33f), 2);
        foreach (float k in new[] { 0, w - 14 })
        {
            Box(k, 5, 0, 14, 6, w, limestone * .76f, 2); Box(0, 4, k, w, 6, 14, limestone * .76f, 2);
            Box(-5, -w, k, w + 10, w, 14, timber * 1.25f, 2);
        }
        var a = P(12, 11, 9); var d = ex * (w - 25) + ez * (w - 27);
        Quad(a, a + ez * 15, a + d, a + d - ez * 15, timber * 1.3f, 2);
    }
    static void Near()
    {
        Set(); Box(0, 0, -165, W, 38, 243, limestone, 1);
        for (float x = 0; x < W; x += 256)
        {
            Box(x, 4, 65, 255, 46, 12, limestone * .9f, 1);
        }
        foreach (int x in new[] { 255, 2175, 4500, 6340 })
        {
            Set(x, 36, 0, .08f);
            Box(0, -29, 0, 463, 29, 147, sand, 1); Box(-3, -45, 147, 469, 54, 16, white);
            Crate(x + 125, 226, 0, 135, .24f); Crate(x + 3, 265, 0, 119, -.1f);
            Crate(x + 84, 234, 134, 106, .08f);
        }
        Palm(88, 82, 794, 297); Palm(2160, 112, 664, 272); Palm(3350, 63, 855, 285); Palm(5280, 0, 653, 320); Palm(7310, 12, 742, 270);
    }
    static void Main(string[] args)
    {
        bool master = args.Contains("--master");
        string folder = master ? "tmp/panorama-masters" : "assets/environment";
        Directory.CreateDirectory(folder);
        for (int i = 1; i <= 4; i++)
        {
            Reset(); rng = new Random(2483 * i);
            if (i == 2) Distance(); if (i == 3) Town(); if (i == 4) Near();
            Export(i, new[] { "", "sky", "ridge", "town", "court" }[i], folder, master ? 1 : 2);
        }
    }
}
