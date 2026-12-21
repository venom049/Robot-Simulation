using static System.MathF;
using V = System.Numerics.Vector3;
partial class Facility
{
    // Profiles of revolution are rendered into the same wrapped shadow map as the buildings.
    static void Shell(float r1, float r2, float z1, float z2, V color, int mat)
    {
        V a = P(r1, 0, z1), b = P(r2, 0, z2);
        for (int i = 1; i <= 128; i++)
        {
            float t = i * PI / 64;
            V u = P(r1 * Cos(t), r1 * Sin(t), z1), v = P(r2 * Cos(t), r2 * Sin(t), z2);
            Quad(a, b, v, u, color * (mat == Cement ? 1 + Hash(i, 9) * .035f : 1), mat);
            a = u; b = v;
        }
    }
    static void Tower(float x, float y, float height, float radius)
    {
        Set(x, y);
        float Profile(float t) => radius * Sqrt(1 + 5.8f * (t - .704f) * (t - .704f));
        V color = C(0xC1C7C7);
        for (int i = 0; i < 32; i++)
        {
            float t = i / 32f, u = (i + 1) / 32f;
            Shell(Profile(t), Profile(u), height * t, height * u, color, Cement);
            if (i % 3 == 2) Shell(Profile(u) + 1, Profile(u) + 1, height * u - 2, height * u, color * .79f, Cement);
        }
        float r = Profile(1);
        Shell(r + 5, r + 5, height - 13, height + 3, grey, Cement);
        Shell(r + 5, r - 9, height + 3, height + 3, white, Cement);
        Shell(r - 9, r - 9, height - 89, height + 3, dark, Cement);
        Shell(.1f, r - 9, height - 89, height - 89, dark, 0);
        for (int i = 0; i < 18; i++)
        {
            float t = i * PI / 9;
            var b = P(r * Cos(t), r * Sin(t), height);
            Rod(b, b + ez * 10, 1.4f, dark);
        }
    }
    static void Stack(float x, float y, float h)
    {
        Set(x, y);
        Shell(41, 23, 0, h, white, Cement);
        for (int i = 0; i < 3; i++) Shell(24 + i * 1.1f, 24 + i * 1.1f, h - 47 - 62 * i, h - 20 - 62 * i, red, Panel);
        Shell(26, 26, h - 8, h + 3, dark, Steel);
        Shell(.1f, 26, h + 3, h + 3, dark, Steel);
    }
    static void Distance()
    {
        Tower(1140, -618, 756, 111); Tower(738, -210, 924, 148);
        Tower(3580, -560, 811, 130); Tower(4060, -275, 939, 149);
        Tower(6760, -407, 882, 138); Tower(7160, -190, 750, 102);
        foreach (int x in new[] { 1622, 1690, 3112, 5085, 5144, 7520 }) Stack(x, -405, R(682, 850));
        for (int j = 0; j < 2; j++)
        {
            for (float x = -87; x < W - 87;)
            {
                float w = R(140, 423), h = R(195, 485);
                Set(x, j * 310 - 363, 0, R(-.17f, .19f));
                Box(0, -150, 0, w, 150, h, Pick(0xB7C7D2, 0xDFE6E7, 0xA0BDCE), Panel);
                Box(0, 0, h - 46, w, 4, 32, enamel);
                Box(-4, -155, h, w + 8, 165, 6, white);
                Windows(14, h - 110, w - 28, 39, (int)(w / 41));
                for (int k = 0; k < 3; k++)
                {
                    float u = R(5, w - 59);
                    Box(u, -84, h, 54, 77, 31, zinc, Steel);
                    Vent(u + 4, -4, h + 8, 47, 21);
                }
                if (Chance(.36f)) Rod(P(44, -25, h), P(44, -25, h + 107), 2, grey);
                x += w + R(3, 90);
            }
        }
    }
    static void Tank(float x, float y, float r, float h)
    {
        Set(x, y);
        Shell(r, r, 0, h, chrome, Steel);
        for (int i = 1; i <= 8; i++)
        {
            float t = (i - 1) * PI / 16, u = i * PI / 16;
            Shell(r * Cos(t), r * Cos(u), h + r * .4f * Sin(t), h + r * .4f * Sin(u), white, Steel);
        }
        for (float z = 21; z < h; z += 102) Shell(r + 2, r + 2, z, z + 3, zinc, Steel);
        Shell(r + 3, r + 3, h - 106, h - 36, enamel, Panel);
        Shell(r + 3, r + 3, h - 123, h - 113, navy, Panel);
        Shell(r + 6, r + 6, h - 6, h + 5, grey, Steel);
        Shell(r + 4, r + 4, 0, 58, grey, Cement);
        Shell(22, 22, h + r * .38f, h + r * .38f + 19, dark, Steel);
        Shell(0, 27, h + r * .38f + 19, h + r * .38f + 19, zinc, Steel);
        for (int j = 0; j < 32; j++)
        {
            float t = j * PI / 16, u = t + PI / 16;
            V a = P(r * Cos(t), r * Sin(t), h), b = P(r * Cos(u), r * Sin(u), h);
            Rod(a, a + ez * 45, 2.4f, yellow);
            foreach (int z in new[] { 22, 45 }) Rod(a + ez * z, b + ez * z, 2, yellow);
        }
        Ladder(-22, r + 17, 28, h);
        Pipe(9, chrome, P(r * .55f, r * .88f, 0), P(r * .55f, r * .88f, h + 53), P(r * .22f, 0, h + 53), P(r * .22f, 0, h));
        for (int i = 0; i < 4; i++) Box(r * .55f - 3, r * .73f, 118 + i * h / 5, 7, r * .2f, 7, navy);
    }
    static void Hall(float x, float y, float w, float h, float yaw, int number, bool open = false)
    {
        Set(x, y, 0, yaw);
        float depth = 410, band = h * .68f;
        Box(0, -depth, 0, w, depth, h, white, Panel);
        Box(0, -depth, 0, w, depth + 8, 109, grey, Cement);
        Box(-3, -depth, band - 46, w + 6, depth + 9, 98, enamel, Panel);
        Box(-3, -depth, band - 70, w + 6, depth + 9, 12, navy);
        for (float u = 0; u < w; u += 15)
        {
            Box(u, 0, 110, 3, 5, band - 158, white, Panel);
            Box(u, 0, band + 52, 3, 5, h - band - 52, white, Panel);
            Box(u, 8, band - 45, 3, 5, 95, enamel, Panel);
        }
        for (float k = -depth; k < 0; k += 15) foreach (float u in new[] { -3f, w }) Box(u, k, 107, 3, 4, h - 107, chrome);
        Box(-10, -depth - 10, h - 10, w + 20, depth + 24, 12, navy);
        Box(-7, -depth, h, w + 14, depth + 13, 5, zinc);
        Windows(33, h - 116, w - 70, 76, (int)(w / 56));
        float dw = Min(w * .47f, 307), dh = Min(268, band - 112);
        Dock(55, dw, dh, open);
        if (w > 668)
        {
            Dock(w - dw - 63, dw, dh, false);
        }
        else
        {
            Vent(w * .66f, 8, dh * .54f, w * .235f, dh * .39f);
            Box(w * .68f, 8, 0, 69, 13, dh * .47f, navy);
            Box(w * .68f + 6, 21, dh * .23f, 56, 3, dh * .20f, zinc, Glass);
        }
        Sign(number, 48, 16, band - 32, 67);
        foreach (float u in new[] { 18f, w - 23 })
        {
            Pipe(5, zinc, P(u, 21, 0), P(u, 21, h - 11), P(u, -8, h - 11));
            for (int i = 1; i < 6; i++) Box(u - 8, 9, i * h / 6, 16, 18, 4, dark);
        }
        for (float u = 55; u < w - 136; u += 288)
        {
            Box(u, -210, h, 128, 111, 64, chrome, Panel);
            Vent(u + 9, -100, h + 12, 109, 40);
            Rod(P(u + 57, -133, h + 62), P(u + 57, -133, h + 73), 34, zinc, 32);
            Box(u + 149, -182, h, 55, 72, 43, zinc);
        }
        Rail(w * .55f, -12, h + 2, w * .43f, 39);
        if (number % 2 == 1) Ladder(w - 85, 30, 30, h);
        else Pipe(4, red, P(dw + 95, 30, 0), P(dw + 95, 30, dh + 75), P(w - 36, 30, dh + 75), P(w - 36, 30, 0));
    }
    static void Gantry(float x, float y, float z, float w, float yaw)
    {
        Set(x, y, 0, yaw);
        int n = (int)Ceiling(w / 143); float step = w / n;
        for (int i = 0; i <= n; i++)
        {
            float u = i * step;
            if (i % 3 == 0 || i == n)
            {
                Beam(P(u, 0, 0), P(u, 0, z + 18), 21, navy);
                Box(u - 24, -26, 0, 48, 50, 60, grey, Cement);
                if (i > 0) Beam(P(u, 0, z - 100), P(u - 98, 0, z), 16, navy);
                if (i < n) Beam(P(u, 0, z - 100), P(u + 98, 0, z), 16, navy);
            }
            if (i < n)
            {
                Beam(P(u, 1, z + 12), P(u + step, 1, z + 101), 11, enamel);
                Beam(P(u + step, 2, z + 12), P(u, 2, z + 101), 11, enamel);
            }
            Box(u - 5, -25, z, 10, 54, 119, navy);
        }
        foreach (int t in new[] { 0, 108 }) Box(-12, -51, z + t, w + 24, 101, 14, navy);
        for (int i = 0; i < 3; i++)
        {
            V p = P(0, 42, z + 23 + 31 * i);
            Rod(p, p + w * ex, 13, i == 0 ? enamel : chrome, 24);
            for (float j = 17; j < w; j += 218) Rod(p + j * ex, p + (j + 6) * ex, 16, zinc, 16);
        }
        Rail(0, 43, z + 121, w, 49);
        // Turn both ends into vertical risers on the same parallax plane.
        foreach (int side in new[] { -1, 1 })
        {
            float u = side < 0 ? 0 : w;
            for (int i = 0; i < 3; i++)
            {
                float d = u + side * (32 + i * 36);
                Pipe(13, i == 0 ? enamel : chrome, P(u, 42, z + 23 + 31 * i), P(d, 42, z + 23 + 31 * i), P(d, 42, 15));
                Box(d - 20, 19, 3, 40, 46, 51, grey, Cement);
            }
            for (float a = 85; a < z - 20; a += 154) Box(u - (side < 0 ? 122 : 0), 22, a, 123, 44, 8, navy, Steel);
        }
    }
    static void Town()
    {
        Hall(-334, -208, 620, 598, .17f, 9);
        Tank(280, 18, 193, 673);
        Hall(549, -277, 548, 443, -.25f, 3);
        Hall(1161, -431, 734, 531, .19f, 12, true);
        Gantry(528, 28, 193, 1292, .025f);
        Hall(1928, 83, 792, 730, -.28f, 7, true);
        Hall(2732, -180, 592, 609, .23f, 8);
        Tank(3520, -44, 154, 588);
        Gantry(3215, 93, 370, 992, -.12f);
        Tank(3927, -180, 225, 485);
        Hall(4215, 75, 982, 764, -.13f, 14);
        Hall(5148, -154, 547, 583, .11f, 15);
        Tank(5902, -178, 175, 760);
        Tank(6300, -202, 207, 695);
        Gantry(5572, 42, 346, 1236, .16f);
        Hall(6650, -122, 665, 558, .08f, 2, true);
        Hall(7338, -196, 520, 666, -.22f, 5);
    }
    static void Container(float x, float y, float yaw)
    {
        Set(x, y, 0, yaw); V paint = Pick(0x587890, 0x436582, 0x758895);
        Box(0, -102, 0, 298, 102, 131, paint, Panel);
        for (float i = 3; i < 295; i += 13) Box(i, 0, 2, 6, 4, 126, paint, Panel);
        foreach (int t in new[] { 1, 124 }) Box(-3, -103, t, 304, 110, 8, paint * .84f);
        for (int i = 0; i < 3; i++) Box(214, 5, 109 - 7 * i, 43 - i * 9, 1, 3, white);
    }
    static void Pallets(float x, float y)
    {
        Set(x, y, 0, .19f);
        for (int i = 0; i < 5; i++)
        {
            Box(0, -89, 26 * i, 127, 89, 6, C(0xA78862));
            for (int j = 0; j < 3; j++) Box(54 * j, -86, 26 * i + 6, 16, 83, 12, C(0x906F50));
            Box(0, -89, 26 * i + 18, 127, 89, 8, C(0xC5AE86));
        }
    }
    static void Near()
    {
        Set(); Box(0, -65, -260, W, 68, 302, grey, Cement);
        for (float x = 0; x < W; x += 256) Box(x, -64, 42, 254, 89, 12, chrome, Cement);
        foreach (int x in new[] { -84, 2025, 3165, 4800, 5980, 7552 })
        {
            Set(x, 117, 0, -.05f);
            Box(0, -55, 0, 476, 56, 115, zinc, Cement);
            Box(-5, -58, 115, 486, 61, 9, dark);
            Rail(0, -12, 124, 472, 72);
            Bumper(8, 3, 79, 145);
            for (int i = 0; i < 3; i++) Box(215 + 78 * i, 1, 18, 4, 2, 93, grey);
        }
        foreach (int x in new[] { -299, 2560, 5500 })
        {
            Set(x, 132);
            for (int i = 0; i < 3; i++)
            {
                float u = 448 - i * 48;
                Pipe(17, chrome, P(i * 48, 15, 23), P(i * 48, 15, 377 + i * 52), P(u, 15, 377 + i * 52), P(u, 15, 19));
            }
            Box(305, -6, 0, 11, 32, 565, navy);
            for (int t = 0; t < 4; t++) Box(278, -19, 16 + 83 * t, 187, 65, 9, dark);
        }
        // A covered service bay looking out through a pair of steel portal frames.
        Set(3730, 210, 0, -.094f);
        for (int i = 0; i < 2; i++)
        {
            float u = i * 858;
            Beam(P(u, 0, 0), P(u, 0, 1088), 49, navy);
            Beam(P(u, 0, 810), P(u + (i == 0 ? 164 : -164), 0, 972), 28, navy);
            Box(u - 34, -38, 0, 68, 76, 114, grey, Cement);
            Bumper(u - 34, 35, 108, 68);
            for (int j = 0; j < 5; j++) Box(u - 25, 20, 188 + 143 * j, 50, 11, 6, zinc, Steel);
        }
        Box(-38, -278, 1043, 940, 340, 50, navy);
        foreach (int z in new[] { 962, 1040 }) Beam(P(-25, 0, z), P(880, 0, z), 25, enamel);
        for (int i = 0; i < 10; i++)
        {
            Beam(P(i * 85, 0, 965), P(i * 85 + 43, 0, 1040), 12, zinc);
            Beam(P(i * 85 + 43, 0, 1040), P(i * 85 + 85, 0, 965), 12, zinc);
        }
        for (int j = 0; j < 3; j++)
        {
            float u = 105 + j * 271;
            Rod(P(u, 0, 966), P(u, 0, 904), 3, dark);
            Box(u - 70, -20, 888, 140, 41, 16, grey);
            Box(u - 66, -20, 882, 132, 42, 7, white);
        }
        Gantry(2920, 207, 558, 681, .06f);
        Gantry(4828, 233, 490, 638, -.11f);
        Gantry(7080, 91, 518, 650, .12f);
        Container(433, 87, -.16f); Container(1823, 88, -.13f); Container(3548, 33, .14f);
        Container(5309, 50, .09f); Container(6902, 177, -.25f);
        foreach (int x in new[] { 269, 2076, 3748, 5877, 7324 }) Pallets(x, 299);
    }
    static void Main(string[] args)
    {
        bool master = args.Contains("--master");
        string folder = master ? "tmp/nuke-masters" : "assets/environment";
        Directory.CreateDirectory(folder);
        for (int i = 1; i <= 4; i++)
        {
            Reset(); rng = new Random(2483 * i);
            if (i == 2) Distance(); if (i == 3) Town(); if (i == 4) Near();
            Export(i, new[] { "", "sky", "ridge", "town", "court" }[i], folder, master ? 1 : 2);
        }
    }
}
