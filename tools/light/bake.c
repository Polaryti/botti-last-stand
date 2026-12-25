// Bakes a map's light: how much of the moon and of the open sky reaches the ground and the air over it.
// Run by tools/bake_light.py, which has Godot write the map's triangles (tools/light/dump_map.gd).
//   gcc -O3 -march=native -ffast-math -fopenmp bake.c -o bake -lm
//   bake in.bin out.bin
// in:  int32 half, heights_side, ground_side, volume_side, layers, triangles, lamps, lamp_ground_side,
//      lamp_volume_side; float moon[3], top; float heights[side*side] (2 m apart); float tri[9*n];
//      float lamp[8*m] (place, colour times energy, reach, fall)
// out: uint8 ground[side*side*2] (moon, sky), uint8 volume[layers*side*side*2], and with any lamps
//      uint8 lamp_ground[side*side*3], uint8 lamp_volume[layers*side*side*3]: the square root of a quarter
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { float x, y, z; } V;
typedef struct { float lo[3], hi[3]; int32_t left, count; } Node; // count 0: children at left, left + 1
typedef struct { float a[3], e1[3], e2[3]; } Tri;

static Tri *tris;
static float (*mid)[3];
static float (*blo)[3], (*bhi)[3];
static int32_t *order;
static Node *nodes;
static int node_count;

static void bound(Node *n) {
	for (int k = 0; k < 3; k++) { n->lo[k] = 1e30f; n->hi[k] = -1e30f; }
	for (int i = n->left; i < n->left + n->count; i++)
		for (int k = 0; k < 3; k++) {
			n->lo[k] = fminf(n->lo[k], blo[order[i]][k]);
			n->hi[k] = fmaxf(n->hi[k], bhi[order[i]][k]);
		}
}

static float area(const float *lo, const float *hi) {
	float x = hi[0] - lo[0], y = hi[1] - lo[1], z = hi[2] - lo[2];
	return x < 0 ? 0 : x * y + y * z + z * x;
}

static void split(int at) {
	Node *n = &nodes[at];
	bound(n);
	if (n->count <= 4) return;
	enum { BINS = 16 };
	float best = 1e30f; int axis = -1, cut = 0;
	float clo[3] = {1e30f, 1e30f, 1e30f}, chi[3] = {-1e30f, -1e30f, -1e30f};
	for (int i = n->left; i < n->left + n->count; i++)
		for (int k = 0; k < 3; k++) { clo[k] = fminf(clo[k], mid[order[i]][k]); chi[k] = fmaxf(chi[k], mid[order[i]][k]); }
	for (int k = 0; k < 3; k++) {
		float w = chi[k] - clo[k];
		if (w < 1e-4f) continue;
		float lo[BINS][3], hi[BINS][3]; int c[BINS] = {0};
		for (int b = 0; b < BINS; b++) for (int q = 0; q < 3; q++) { lo[b][q] = 1e30f; hi[b][q] = -1e30f; }
		for (int i = n->left; i < n->left + n->count; i++) {
			int t = order[i], b = (int)((mid[t][k] - clo[k]) / w * BINS); if (b >= BINS) b = BINS - 1;
			c[b]++;
			for (int q = 0; q < 3; q++) { lo[b][q] = fminf(lo[b][q], blo[t][q]); hi[b][q] = fmaxf(hi[b][q], bhi[t][q]); }
		}
		float ra[BINS]; int rc[BINS]; float l[3] = {1e30f, 1e30f, 1e30f}, h[3] = {-1e30f, -1e30f, -1e30f}; int s = 0;
		for (int b = BINS - 1; b > 0; b--) {
			s += c[b];
			for (int q = 0; q < 3; q++) { l[q] = fminf(l[q], lo[b][q]); h[q] = fmaxf(h[q], hi[b][q]); }
			ra[b] = area(l, h); rc[b] = s;
		}
		for (int q = 0; q < 3; q++) { l[q] = 1e30f; h[q] = -1e30f; } s = 0;
		for (int b = 0; b < BINS - 1; b++) {
			s += c[b];
			for (int q = 0; q < 3; q++) { l[q] = fminf(l[q], lo[b][q]); h[q] = fmaxf(h[q], hi[b][q]); }
			if (!s || !rc[b + 1]) continue;
			float cost = area(l, h) * s + ra[b + 1] * rc[b + 1];
			if (cost < best) { best = cost; axis = k; cut = b; }
		}
	}
	if (axis < 0) return;
	float w = chi[axis] - clo[axis];
	int i = n->left, j = n->left + n->count - 1;
	while (i <= j) {
		int b = (int)((mid[order[i]][axis] - clo[axis]) / w * BINS); if (b >= BINS) b = BINS - 1;
		if (b <= cut) i++; else { int t = order[i]; order[i] = order[j]; order[j--] = t; }
	}
	int left = i - n->left;
	if (left == 0 || left == n->count) return;
	int kids = node_count; node_count += 2;
	nodes[kids] = (Node){.left = n->left, .count = left};
	nodes[kids + 1] = (Node){.left = i, .count = n->count - left};
	n->left = kids; n->count = 0;
	split(kids); split(kids + 1);
}

// The nearest thing hit within far, or far; *back is set if it was hit from behind.
static float cast(V o, V d, float far, int any, int *back) {
	int stack[64], top = 0; stack[top++] = 0;
	float id[3] = {1.0f / (fabsf(d.x) < 1e-9f ? 1e-9f : d.x), 1.0f / (fabsf(d.y) < 1e-9f ? 1e-9f : d.y), 1.0f / (fabsf(d.z) < 1e-9f ? 1e-9f : d.z)};
	float oo[3] = {o.x, o.y, o.z};
	while (top) {
		Node *n = &nodes[stack[--top]];
		float t0 = 0, t1 = far;
		for (int k = 0; k < 3; k++) {
			float a = (n->lo[k] - oo[k]) * id[k], b = (n->hi[k] - oo[k]) * id[k];
			if (a > b) { float t = a; a = b; b = t; }
			if (a > t0) t0 = a;
			if (b < t1) t1 = b;
		}
		if (t0 > t1) continue;
		if (n->count == 0) { stack[top++] = n->left; stack[top++] = n->left + 1; continue; }
		for (int i = n->left; i < n->left + n->count; i++) {
			Tri *t = &tris[order[i]];
			float px = d.y * t->e2[2] - d.z * t->e2[1], py = d.z * t->e2[0] - d.x * t->e2[2], pz = d.x * t->e2[1] - d.y * t->e2[0];
			float det = t->e1[0] * px + t->e1[1] * py + t->e1[2] * pz;
			if (fabsf(det) < 1e-10f) continue;
			float inv = 1.0f / det, sx = o.x - t->a[0], sy = o.y - t->a[1], sz = o.z - t->a[2];
			float u = (sx * px + sy * py + sz * pz) * inv;
			if (u < 0 || u > 1) continue;
			float qx = sy * t->e1[2] - sz * t->e1[1], qy = sz * t->e1[0] - sx * t->e1[2], qz = sx * t->e1[1] - sy * t->e1[0];
			float v = (d.x * qx + d.y * qy + d.z * qz) * inv;
			if (v < 0 || u + v > 1) continue;
			float at = (t->e2[0] * qx + t->e2[1] * qy + t->e2[2] * qz) * inv;
			if (at > 1e-3f && at < far) { far = at; if (back) *back = det > 0; if (any) return far; } // (Godot's front faces wind clockwise)
		}
	}
	return far;
}

static inline uint32_t next(uint32_t *s) { *s ^= *s << 13; *s ^= *s >> 17; *s ^= *s << 5; return *s; }
static inline float rnd(uint32_t *s) { return (next(s) >> 8) / 16777216.0f; }
static V norm(V a) { float l = 1.0f / sqrtf(a.x * a.x + a.y * a.y + a.z * a.z); return (V){a.x * l, a.y * l, a.z * l}; }

static int half, hside, gside, vside, layers, count;
static float moon[3], ceiling_m, *heights;

static float land(float x, float z, V *n) {
	float fx = fminf(fmaxf((x + half) / 2.0f, 0), hside - 1.001f), fz = fminf(fmaxf((z + half) / 2.0f, 0), hside - 1.001f);
	int i = (int)fx, j = (int)fz; float u = fx - i, v = fz - j; float *k = heights + j * hside + i;
	float a = k[0], b = k[1], c = k[hside], d = k[hside + 1], y, dx, dz;
	if (u + v <= 1) { y = a + (b - a) * u + (c - a) * v; dx = b - a; dz = c - a; }
	else { y = d + (c - d) * (1 - u) + (b - d) * (1 - v); dx = d - c; dz = d - b; }
	if (n) *n = norm((V){-dx / 2, 1, -dz / 2});
	return y;
}

static float moonlight(V o, int rays, uint32_t *s) {
	int lit = 0;
	V m = {moon[0], moon[1], moon[2]};
	float far = 160;
	if (m.x * m.x + m.y * m.y + m.z * m.z > 16) { // no way but a place: a sun that hangs over the land (Endins)
		m = (V){m.x - o.x, m.y - o.y, m.z - o.z};
		far = sqrtf(m.x * m.x + m.y * m.y + m.z * m.z);
		m = norm(m);
		far -= 24; // (its eyelid, and the hands that hold it)
	}
	for (int i = 0; i < rays; i++) {
		float r = 0.045f; // the moon's edge, softened
		V d = norm((V){m.x + (rnd(s) * 2 - 1) * r, m.y + (rnd(s) * 2 - 1) * r, m.z + (rnd(s) * 2 - 1) * r});
		if (cast(o, d, far, 1, 0) >= far) lit++;
	}
	return (float)lit / rays;
}

typedef struct { V at; float col[3], reach, fall; } Lamp;
static Lamp *lamps;
static int lamp_count, lgside, lvside;

static float keep(float e) { float k = sqrtf(e / 4.0f); return k > 1 ? 1 : k; }

// What the lamps give a place, as Godot's OmniLight3D fades; with a face, by how it is turned to them.
static void lamplight(V o, const V *face, float *out, uint32_t *s) {
	out[0] = out[1] = out[2] = 0;
	for (int i = 0; i < lamp_count; i++) {
		Lamp *l = &lamps[i];
		V d = {l->at.x - o.x, l->at.y - o.y, l->at.z - o.z};
		float far = sqrtf(d.x * d.x + d.y * d.y + d.z * d.z);
		if (far >= l->reach || far < 1e-3f) continue;
		float nd = far / l->reach; nd *= nd; nd *= nd; nd = 1 - nd;
		float e = nd * nd * powf(fmaxf(far, 0.35f), -l->fall);
		if (face) e *= fmaxf(0.12f, (d.x * face->x + d.y * face->y + d.z * face->z) / far); else e *= 0.6f;
		int seen = 0; enum { RAYS = 8 };
		for (int r = 0; r < RAYS; r++) {
			V t = {l->at.x + (rnd(s) - 0.5f) * 0.5f - o.x, l->at.y + (rnd(s) - 0.5f) * 0.4f - o.y, l->at.z + (rnd(s) - 0.5f) * 0.5f - o.z};
			float to = sqrtf(t.x * t.x + t.y * t.y + t.z * t.z), stop = to - 0.55f; // (its own post and cage throw none)
			if (stop <= 0.02f || cast(o, norm(t), stop, 1, 0) >= stop) seen++;
		}
		e *= (float)seen / RAYS;
		for (int k = 0; k < 3; k++) out[k] += l->col[k] * e;
	}
}

int main(int argc, char **argv) {
	FILE *f = fopen(argv[1], "rb");
	int32_t head[9]; if (fread(head, 4, 9, f) != 9) return 1;
	lamp_count = head[6]; lgside = head[7]; lvside = head[8];
	half = head[0]; hside = head[1]; gside = head[2]; vside = head[3]; layers = head[4]; count = head[5];
	if (fread(moon, 4, 3, f) != 3 || fread(&ceiling_m, 4, 1, f) != 1) return 1;
	heights = malloc(4L * hside * hside); if (fread(heights, 4, (long)hside * hside, f) != (size_t)hside * hside) return 1;
	float *raw = malloc(36L * count); if (fread(raw, 36, count, f) != (size_t)count) return 1;
	lamps = malloc(sizeof(Lamp) * (lamp_count + 1)); if (fread(lamps, sizeof(Lamp), lamp_count, f) != (size_t)lamp_count) return 1; fclose(f);
	tris = malloc(sizeof(Tri) * count); mid = malloc(12L * count); blo = malloc(12L * count); bhi = malloc(12L * count); order = malloc(4L * count);
	for (int i = 0; i < count; i++) {
		float *t = raw + 9L * i; order[i] = i;
		for (int k = 0; k < 3; k++) {
			tris[i].a[k] = t[k]; tris[i].e1[k] = t[3 + k] - t[k]; tris[i].e2[k] = t[6 + k] - t[k];
			blo[i][k] = fminf(t[k], fminf(t[3 + k], t[6 + k])); bhi[i][k] = fmaxf(t[k], fmaxf(t[3 + k], t[6 + k])); mid[i][k] = (blo[i][k] + bhi[i][k]) * 0.5f;
		}
	}
	nodes = malloc(sizeof(Node) * (2L * count + 2)); nodes[0] = (Node){.left = 0, .count = count}; node_count = 1; split(0);
	uint8_t *ground = malloc(2L * gside * gside), *vol = malloc(2L * layers * vside * vside), *bad = calloc((long)layers * vside * vside, 1);
#pragma omp parallel for schedule(dynamic, 8)
	for (int j = 0; j < gside; j++) {
		uint32_t s = 7919u * (j + 1) + 1;
		for (int i = 0; i < gside; i++) {
			float x = (i + 0.5f) / gside * 2 * half - half, z = (j + 0.5f) / gside * 2 * half - half; V n;
			float y = land(x, z, &n); uint8_t *p = ground + 2L * (j * (long)gside + i);
			if (y < -20) { p[0] = p[1] = 255; continue; }
			V o = {x + n.x * 0.08f, y + n.y * 0.08f, z + n.z * 0.08f};
			float open = 0, all = 0; enum { RAYS = 40 }; float turn = rnd(&s);
			for (int r = 0; r < RAYS; r++) {
				float u = (r + rnd(&s)) / RAYS, a = (r * 0.61803399f + turn) * 6.2831853f, c = sqrtf(1 - u), q = sqrtf(u);
				V t = fabsf(n.y) < 0.99f ? norm((V){n.z, 0, -n.x}) : (V){1, 0, 0}; V b = {n.y * t.z - n.z * t.y, n.z * t.x - n.x * t.z, n.x * t.y - n.y * t.x};
				V d = {t.x * cosf(a) * q + b.x * sinf(a) * q + n.x * c, t.y * cosf(a) * q + b.y * sinf(a) * q + n.y * c, t.z * cosf(a) * q + b.z * sinf(a) * q + n.z * c};
				float hit = cast(o, d, 9, 0, 0); float k = hit / 9; open += k * (2 - k); all += 1;
			}
			p[0] = (uint8_t)(moonlight(o, 14, &s) * 255 + 0.5f); p[1] = (uint8_t)(open / all * 255 + 0.5f);
		}
	}
#pragma omp parallel for schedule(dynamic, 4)
	for (int j = 0; j < vside; j++) {
		uint32_t s = 104729u * (j + 1) + 3;
		for (int i = 0; i < vside; i++) {
			float x = (i + 0.5f) / vside * 2 * half - half, z = (j + 0.5f) / vside * 2 * half - half, y0 = land(x, z, 0);
			for (int l = 0; l < layers; l++) {
				float k = (float)l / (layers - 1), y = y0 + ceiling_m * k * k + (l == 0 ? 0.2f : 0); long at = (l * (long)vside + j) * vside + i; uint8_t *p = vol + 2 * at;
				if (y0 < -20) { p[0] = p[1] = 255; continue; }
				V o = {x, y, z}; float open = 0; int behind = 0; enum { RAYS = 44 }; float turn = rnd(&s);
				for (int r = 0; r < RAYS; r++) {
					float up = 1 - 1.15f * (r + rnd(&s)) / RAYS, a = (r * 0.61803399f + turn) * 6.2831853f, q = sqrtf(fmaxf(0, 1 - up * up)); int back = 0;
					float hit = cast(o, (V){cosf(a) * q, up, sinf(a) * q}, 7, 0, &back); if (hit < 7 && back) behind++;
					float w = hit / 7; open += w * (2 - w);
				}
				p[0] = (uint8_t)(moonlight(o, 10, &s) * 255 + 0.5f); p[1] = (uint8_t)(open / RAYS * 255 + 0.5f);
				bad[at] = behind > RAYS / 4;
			}
		}
	}
	// Inside a wall or a trunk there is no light to speak of: it takes what is round about it.
	for (int pass = 0; pass < 3; pass++) {
		uint8_t *was = malloc((long)layers * vside * vside); memcpy(was, bad, (long)layers * vside * vside);
		for (int l = 0; l < layers; l++) for (int j = 1; j < vside - 1; j++) for (int i = 1; i < vside - 1; i++) {
			long at = (l * (long)vside + j) * vside + i; if (!was[at]) continue;
			int sum[2] = {0, 0}, n = 0;
			for (int dj = -1; dj <= 1; dj++) for (int di = -1; di <= 1; di++) { long o = at + dj * vside + di; if (was[o]) continue; sum[0] += vol[2 * o]; sum[1] += vol[2 * o + 1]; n++; }
			if (n) { vol[2 * at] = sum[0] / n; vol[2 * at + 1] = sum[1] / n; bad[at] = 0; }
		}
		free(was);
	}
	// Smoothed a little along the ground: the grain of the squares must not show on a pale wall.
	uint8_t *soft = malloc(2L * layers * vside * vside); memcpy(soft, vol, 2L * layers * vside * vside);
	for (int l = 0; l < layers; l++) for (int j = 1; j < vside - 1; j++) for (int i = 1; i < vside - 1; i++) for (int k = 0; k < 2; k++) {
		static const int w[3] = {1, 2, 1}; int sum = 0; long at = (l * (long)vside + j) * vside + i;
		for (int dj = -1; dj <= 1; dj++) for (int di = -1; di <= 1; di++) sum += soft[2 * (at + dj * vside + di) + k] * w[di + 1] * w[dj + 1];
		vol[2 * at + k] = (sum + 8) / 16;
	}
	f = fopen(argv[2], "wb"); fwrite(ground, 2, (long)gside * gside, f); fwrite(vol, 2, (long)layers * vside * vside, f);
	if (lamp_count) {
		long cells = (long)layers * lvside * lvside;
		uint8_t *lg = calloc(3L * lgside * lgside, 1), *lv = calloc(3 * cells, 1), *shut = calloc(cells, 1);
		float *first = calloc(3 * cells, 4);
#pragma omp parallel for schedule(dynamic, 4)
		for (int j = 0; j < lvside; j++) {
			uint32_t s = 15485863u * (j + 1) + 5;
			for (int i = 0; i < lvside; i++) {
				float x = (i + 0.5f) / lvside * 2 * half - half, z = (j + 0.5f) / lvside * 2 * half - half; int near = 0;
				for (int q = 0; q < lamp_count && !near; q++) near = hypotf(lamps[q].at.x - x, lamps[q].at.z - z) < lamps[q].reach + 7;
				if (!near) continue;
				float y0 = land(x, z, 0);
				for (int l = 0; l < layers; l++) {
					float k = (float)l / (layers - 1); long at = (l * (long)lvside + j) * lvside + i; V o = {x, y0 + ceiling_m * k * k + (l == 0 ? 0.2f : 0), z};
					// (Only what is about it and overhead tells that a place is inside something: a floor may face either way.)
					int behind = 0; for (int r = 0; r < 10; r++) { int back = 0; float a = r * 2.399963f, up = 1 - 1.15f * (r + 0.5f) / 10, q = sqrtf(1 - up * up); if (cast(o, (V){cosf(a) * q, up, sinf(a) * q}, 3, 0, &back) < 3 && back) behind++; }
					if (behind > 3) { shut[at] = 1; continue; }
					lamplight(o, 0, first + 3 * at, &s);
				}
			}
		}
		// Once round again: what lit walls and floors give back, so that a lamp fills its room.
#pragma omp parallel for schedule(dynamic, 4)
		for (int j = 0; j < lvside; j++) {
			uint32_t s = 32452843u * (j + 1) + 5;
			for (int i = 0; i < lvside; i++) {
				float x = (i + 0.5f) / lvside * 2 * half - half, z = (j + 0.5f) / lvside * 2 * half - half; int near = 0;
				for (int q = 0; q < lamp_count && !near; q++) near = hypotf(lamps[q].at.x - x, lamps[q].at.z - z) < lamps[q].reach + 6;
				if (!near) continue;
				float y0 = land(x, z, 0);
				for (int l = 0; l < layers; l++) {
					float k = (float)l / (layers - 1); long at = (l * (long)lvside + j) * lvside + i; if (shut[at]) continue;
					V o = {x, y0 + ceiling_m * k * k + (l == 0 ? 0.2f : 0), z}; float back[3] = {0, 0, 0}; enum { RAYS = 32 };
					for (int r = 0; r < RAYS; r++) {
						float a = r * 2.399963f + rnd(&s), up = 1 - 2 * (r + rnd(&s)) / RAYS, q = sqrtf(fmaxf(0, 1 - up * up)); V d = {cosf(a) * q, up, sinf(a) * q};
						float hit = cast(o, d, 8, 0, 0); if (hit >= 8) continue;
						hit = fmaxf(0, hit - 0.35f); float px = o.x + d.x * hit, py = o.y + d.y * hit, pz = o.z + d.z * hit;
						int ci = (px + half) / (2 * half) * lvside, cj = (pz + half) / (2 * half) * lvside; if (ci < 0 || cj < 0 || ci >= lvside || cj >= lvside) continue;
						float h = sqrtf(fmaxf(0, py - land(px, pz, 0)) / ceiling_m) * (layers - 1); int cl = h + 0.5f; if (cl >= layers) continue;
						for (int c = 0; c < 3; c++) back[c] += first[3 * ((cl * (long)lvside + cj) * lvside + ci) + c];
					}
					static const float tone[3] = {0.55f, 0.46f, 0.36f};
					for (int c = 0; c < 3; c++) lv[3 * at + c] = (uint8_t)(keep(first[3 * at + c] + back[c] / RAYS * tone[c]) * 255 + 0.5f);
				}
			}
		}
		for (int pass = 0; pass < 2; pass++) {
			uint8_t *was = malloc(cells); memcpy(was, shut, cells);
			for (int l = 0; l < layers; l++) for (int j = 1; j < lvside - 1; j++) for (int i = 1; i < lvside - 1; i++) {
				long at = (l * (long)lvside + j) * lvside + i; if (!was[at]) continue; int sum[3] = {0, 0, 0}, n = 0;
				for (int dj = -1; dj <= 1; dj++) for (int di = -1; di <= 1; di++) { long o = at + dj * lvside + di; if (was[o]) continue; for (int c = 0; c < 3; c++) sum[c] += lv[3 * o + c]; n++; }
				if (n) { for (int c = 0; c < 3; c++) lv[3 * at + c] = sum[c] / n; shut[at] = 0; }
			}
			free(was);
		}
#pragma omp parallel for schedule(dynamic, 8)
		for (int j = 0; j < lgside; j++) {
			uint32_t s = 49979687u * (j + 1) + 5;
			for (int i = 0; i < lgside; i++) {
				float x = (i + 0.5f) / lgside * 2 * half - half, z = (j + 0.5f) / lgside * 2 * half - half; V n; float y = land(x, z, &n), e[3];
				lamplight((V){x + n.x * 0.1f, y + n.y * 0.1f, z + n.z * 0.1f}, &n, e, &s);
				int ci = (x + half) / (2 * half) * lvside, cj = (z + half) / (2 * half) * lvside;
				for (int c = 0; c < 3; c++) { float round = lv[3 * (((long)lvside + cj) * lvside + ci) + c] / 255.0f; round = round * round * 4 * 0.16f; lg[3 * (j * (long)lgside + i) + c] = (uint8_t)(keep(e[c] + round) * 255 + 0.5f); }
			}
		}
		fwrite(lg, 3, (long)lgside * lgside, f); fwrite(lv, 3, cells, f);
	}
	fclose(f);
	return 0;
}
