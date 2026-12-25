// What the eye finds wrong on a map and no test of the rules does (tools/map_faults.py):
//   SHIMMER  two faces of different colours in one plane, both to be seen, that apart.gdshaderinc cannot tell
//            apart: they flicker through one another
//   FLOATS   a thing that touches neither the land nor anything that stands on it
// In: half, side, heights seen, heights walked, then faces of 13 floats (three corners, a colour, 1 if apart.gdshaderinc draws it and 2 more if it flies).
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <unordered_map>
#include <map>
#include <set>
#include <vector>
using namespace std;
struct V { double x, y, z; };
static V operator-(V a, V b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
static V operator+(V a, V b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
static V operator*(V a, double k) { return {a.x * k, a.y * k, a.z * k}; }
static double dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static V cross(V a, V b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
static double len(V a) { return sqrt(dot(a, a)); }
struct F { V p[3], n, lo, hi; float c[3]; int part; double area, rank; bool apart, flies; };
static vector<F> f;
static vector<int> up;
static int root(int a) { while (up[a] != a) a = up[a] = up[up[a]]; return a; }

static double seg_seg(V p1, V q1, V p2, V q2) {
	V d1 = q1 - p1, d2 = q2 - p2, r = p1 - p2;
	double a = dot(d1, d1), e = dot(d2, d2), g = dot(d2, r), s, t;
	double c = dot(d1, r), b = dot(d1, d2), den = a * e - b * b;
	if (a < 1e-12 || e < 1e-12) return 1e9;
	s = den > 1e-12 ? min(1.0, max(0.0, (b * g - c * e) / den)) : 0.0;
	t = (b * s + g) / e;
	if (t < 0) { t = 0; s = min(1.0, max(0.0, -c / a)); } else if (t > 1) { t = 1; s = min(1.0, max(0.0, (b - c) / a)); }
	return len((p1 + d1 * s) - (p2 + d2 * t));
}
static bool inside(const F &t, V p) {
	for (int i = 0; i < 3; i++) if (dot(cross(t.p[(i + 1) % 3] - t.p[i], p - t.p[i]), t.n) < -1e-7) return false;
	return true;
}
static bool touch(const F &a, const F &b, double near) {
	for (int k = 0; k < 2; k++) {
		const F &s = k ? b : a, &t = k ? a : b;
		for (int i = 0; i < 3; i++) {
			double d = dot(s.p[i] - t.p[0], t.n), e = dot(s.p[(i + 1) % 3] - t.p[0], t.n);
			if (fabs(d) < near && inside(t, s.p[i] - t.n * d)) return true;
			if (d * e < 0 && inside(t, s.p[i] + (s.p[(i + 1) % 3] - s.p[i]) * (d / (d - e)))) return true;
		}
	}
	for (int i = 0; i < 3; i++) for (int j = 0; j < 3; j++)
		if (seg_seg(a.p[i], a.p[(i + 1) % 3], b.p[j], b.p[(j + 1) % 3]) < near) return true;
	return false;
}
// The part two faces of one plane share: its size, and its middle.
static double shared(const F &a, const F &b, V &mid) {
	V u = a.p[1] - a.p[0]; u = u * (1 / len(u)); V v = cross(a.n, u);
	vector<pair<double, double>> poly;
	for (int i = 0; i < 3; i++) poly.push_back({dot(a.p[i] - a.p[0], u), dot(a.p[i] - a.p[0], v)});
	pair<double, double> q[3];
	for (int i = 0; i < 3; i++) q[i] = {dot(b.p[i] - a.p[0], u), dot(b.p[i] - a.p[0], v)};
	for (int i = 0; i < 3 && !poly.empty(); i++) {
		auto A = q[i], B = q[(i + 1) % 3];
		auto side = [&](pair<double, double> p) { return (B.first - A.first) * (p.second - A.second) - (B.second - A.second) * (p.first - A.first); };
		vector<pair<double, double>> out;
		for (size_t k = 0; k < poly.size(); k++) {
			auto P = poly[k], Q = poly[(k + 1) % poly.size()];
			double d = side(P), e = side(Q);
			if (d >= 0) out.push_back(P);
			if ((d > 0 && e < 0) || (d < 0 && e > 0)) out.push_back({P.first + (Q.first - P.first) * d / (d - e), P.second + (Q.second - P.second) * d / (d - e)});
		}
		poly = out;
	}
	double area = 0, mx = 0, my = 0;
	for (size_t k = 0; k < poly.size(); k++) { auto P = poly[k], Q = poly[(k + 1) % poly.size()]; area += (P.first * Q.second - P.second * Q.first) / 2; mx += P.first; my += P.second; }
	if (poly.size() < 3) return 0;
	mid = a.p[0] + u * (mx / poly.size()) + v * (my / poly.size());
	return fabs(area);
}
static const double CELL = 0.5;
static unordered_map<long long, vector<int>> grid;
static long long key(int x, int y, int z) { return ((long long)(x + 4096) << 40) | ((long long)(y + 4096) << 20) | (z + 4096); }
template <class T> static void cells(const F &t, double grow, T each) {
	for (int x = floor((t.lo.x - grow) / CELL); x <= floor((t.hi.x + grow) / CELL); x++)
		for (int y = floor((t.lo.y - grow) / CELL); y <= floor((t.hi.y + grow) / CELL); y++)
			for (int z = floor((t.lo.z - grow) / CELL); z <= floor((t.hi.z + grow) / CELL); z++) {
				V mid = {(x + 0.5) * CELL, (y + 0.5) * CELL, (z + 0.5) * CELL};
				double r = CELL * 0.5 * (fabs(t.n.x) + fabs(t.n.y) + fabs(t.n.z)) + grow;
				if (fabs(dot(mid - t.p[0], t.n)) <= r) each(key(x, y, z));
			}
}
// How far to the first thing in the way, and whether it is seen from within (a back).
static double cast(V o, V d, double most, bool &back) {
	double best = most; back = false;
	set<int> met;
	for (double s = 0; s < best + CELL; s += CELL * 0.45) {
		V p = o + d * min(s, most);
		auto it = grid.find(key(floor(p.x / CELL), floor(p.y / CELL), floor(p.z / CELL)));
		if (it == grid.end()) continue;
		for (int i : it->second) {
			if (!met.insert(i).second) continue;
			const F &t = f[i];
			double down = dot(d, t.n);
			if (fabs(down) < 1e-9) continue;
			double k = dot(t.p[0] - o, t.n) / down;
			if (k > 1e-4 && k < best && inside(t, o + d * k)) { best = k; back = down > 0; }
		}
	}
	return best;
}
// Whether that side of a face can be seen: one within something, or behind a plank laid on it, cannot.
static bool seen(V at, V n) {
	V u = fabs(n.y) < 0.9 ? cross(n, V{0, 1, 0}) : cross(n, V{1, 0, 0}); u = u * (1 / len(u)); V v = cross(n, u);
	int clear = 0;
	for (int k = 0; k < 13; k++) {
		double lean = k == 0 ? 0 : k < 7 ? 0.55 : 1.1, a = k * 1.0472;
		V d = n * cos(lean) + (u * cos(a) + v * sin(a)) * sin(lean);
		bool back;
		double far = cast(at + n * 0.012, d, 14.0, back);
		if (far <= 0.25 || back) continue;
		// Nor one that looks into the hollow of a shut thing: from there all round are backs.
		V q = at + n * 0.012 + d * min(far * 0.8, 1.5);
		int backs = 0;
		for (int e = 0; e < 6; e++) { cast(q, V{cos(e * 1.0472 + 0.2), 0.02, sin(e * 1.0472 + 0.2)}, 30.0, back); backs += back; }
		if (backs < 4) clear++;
	}
	return clear >= 3;
}
int main(int c, char **a) {
	double together = c > 2 ? atof(a[2]) : 0.006;
	FILE *in = fopen(a[1], "rb");
	int half, side;
	if (!in || fread(&half, 4, 1, in) != 1 || fread(&side, 4, 1, in) != 1) return 1;
	vector<float> land(side * side), walk(side * side);
	if (fread(land.data(), 4, side * side, in) != (size_t)side * side || fread(walk.data(), 4, side * side, in) != (size_t)side * side) return 1;
	float r[13];
	map<array<long long, 3>, int> at;
	while (fread(r, 4, 13, in) == 13) {
		F t;
		for (int i = 0; i < 3; i++) t.p[i] = {r[i * 3], r[i * 3 + 1], r[i * 3 + 2]}, t.c[i] = r[9 + i];
		V n = cross(t.p[2] - t.p[0], t.p[1] - t.p[0]); // (Godot's front faces go clockwise)
		t.area = len(n) / 2;
		if (t.area < 1e-7) continue;
		t.n = n * (1 / len(n));
		swap(t.p[1], t.p[2]); // and here the other way
		t.apart = (int)r[12] & 1; t.flies = r[12] > 1.5; t.rank = t.apart ? r[9] * 3.37 + r[10] * 8.85 + r[11] * 6.44 : 0; t.rank -= floor(t.rank); // as apart.gdshaderinc has it
		t.lo = {min({t.p[0].x, t.p[1].x, t.p[2].x}), min({t.p[0].y, t.p[1].y, t.p[2].y}), min({t.p[0].z, t.p[1].z, t.p[2].z})};
		t.hi = {max({t.p[0].x, t.p[1].x, t.p[2].x}), max({t.p[0].y, t.p[1].y, t.p[2].y}), max({t.p[0].z, t.p[1].z, t.p[2].z})};
		int first = -1;
		for (int i = 0; i < 3; i++) {
			array<long long, 3> k = {llround(t.p[i].x * 1000), llround(t.p[i].y * 1000), llround(t.p[i].z * 1000)};
			auto it = at.find(k);
			if (it == at.end()) { it = at.insert({k, (int)up.size()}).first; up.push_back(up.size()); }
			if (first < 0) first = it->second; else up[root(it->second)] = root(first);
		}
		t.part = first;
		f.push_back(t);
	}
	int many = f.size();
	for (auto &t : f) t.part = root(t.part);
	for (int i = 0; i < many; i++) cells(f[i], 0.02, [&](long long k) { grid[k].push_back(i); });
	auto high = [&](double x, double z) {
		double cell = 2.0 * half / (side - 1), gx = (x + half) / cell, gz = (z + half) / cell;
		int i = min(side - 2, max(0, (int)floor(gx))), j = min(side - 2, max(0, (int)floor(gz)));
		double u = min(1.0, max(0.0, gx - i)), v = min(1.0, max(0.0, gz - j)), h[2];
		for (int k = 0; k < 2; k++) { auto &m = k ? walk : land; h[k] = (m[j * side + i] * (1 - u) + m[j * side + i + 1] * u) * (1 - v) + (m[(j + 1) * side + i] * (1 - u) + m[(j + 1) * side + i + 1] * u) * v; }
		return max(h[0], h[1]);
	};
	double lowest = 1e9;
	for (float h : walk) lowest = min(lowest, (double)h);
	// Faces in one plane.
	struct S { double area = 0, clear = 9; bool plain = false; V at; float a[3], b[3]; V n; };
	map<pair<int, int>, S> flick;
	for (auto &cell : grid) {
		auto &l = cell.second;
		for (size_t i = 0; i < l.size(); i++) for (size_t j = i + 1; j < l.size(); j++) {
			const F &p = f[l[i]], &q = f[l[j]];
			double turned = dot(p.n, q.n);
			if (turned < 0.99995 && !(turned < -0.99995 && !p.apart && !q.apart)) continue; // (a plain look shows both sides of a face)
			double off = 0;
			for (int k = 0; k < 3; k++) off = max(off, fabs(dot(q.p[k] - p.p[0], p.n)));
			if (off > together + 0.002 || fabs(dot((q.p[0] + q.p[1] + q.p[2]) * (1 / 3.0) - p.p[0], p.n)) > together) continue;
			if (fabs(p.c[0] - q.c[0]) + fabs(p.c[1] - q.c[1]) + fabs(p.c[2] - q.c[2]) < 0.035) continue;
			// Each pair once: only in the cell where the lower corner of what they share lies.
			V lo = {max(p.lo.x, q.lo.x), max(p.lo.y, q.lo.y), max(p.lo.z, q.lo.z)}, hi = {min(p.hi.x, q.hi.x), min(p.hi.y, q.hi.y), min(p.hi.z, q.hi.z)};
			if (lo.x > hi.x + 0.01 || lo.y > hi.y + 0.01 || lo.z > hi.z + 0.01) continue;
			static set<pair<int, int>> did;
			if (!did.insert({min(l[i], l[j]), max(l[i], l[j])}).second) continue;
			V mid; double area = shared(p, q, mid);
			if (area < 0.0004) continue;
			if (mid.y < high(mid.x, mid.z) + (p.n.y < -0.7 ? 0.3 : -0.02) || (p.n.y < -0.7 && mid.y < lowest + 1) || !seen(mid, p.n)) continue;
			auto &s = flick[{min(p.part, q.part), max(p.part, q.part)}];
			if (area > s.area - 1e-9 || s.area == 0) { s.at = mid; s.n = p.n; for (int k = 0; k < 3; k++) s.a[k] = p.c[k], s.b[k] = q.c[k]; }
			s.area += area; s.plain |= !p.apart && !q.apart; s.clear = min(s.clear, fabs(p.rank - q.rank));
		}
	}
	vector<S> list;
	for (auto &s : flick) if (s.second.area > 0.004) list.push_back(s.second);
	sort(list.begin(), list.end(), [](const S &p, const S &q) { return p.area > q.area; });
	stable_partition(list.begin(), list.end(), [](const S &p) { return p.clear < 0.1; });
	double sum = 0; size_t raw = 0; for (auto &s : list) if (s.clear < 0.1) sum += s.area, raw++;
	printf("SHIMMER %zu places, %.2f m2 (and %zu that the shader parts)\n", raw, sum, list.size() - raw);
	for (auto &s : list) printf("  %s %.3f m2 at (%.2f, %.2f, %.2f) facing (%.2f, %.2f, %.2f) #%02x%02x%02x #%02x%02x%02x%s\n", s.clear < 0.1 ? "shimmer" : "parted", s.area, s.at.x, s.at.y, s.at.z, s.n.x, s.n.y, s.n.z,
		(int)(min(1.f, s.a[0]) * 255), (int)(min(1.f, s.a[1]) * 255), (int)(min(1.f, s.a[2]) * 255), (int)(min(1.f, s.b[0]) * 255), (int)(min(1.f, s.b[1]) * 255), (int)(min(1.f, s.b[2]) * 255), s.plain ? " (in a look of their own)" : "");
	// What holds on to what.
	for (auto &cell : grid) {
		auto &l = cell.second;
		for (size_t i = 0; i < l.size(); i++) for (size_t j = i + 1; j < l.size(); j++) {
			const F &p = f[l[i]], &q = f[l[j]];
			int x = root(p.part), y = root(q.part);
			if (x == y || p.lo.x > q.hi.x + 0.02 || q.lo.x > p.hi.x + 0.02 || p.lo.y > q.hi.y + 0.02 || q.lo.y > p.hi.y + 0.02 || p.lo.z > q.hi.z + 0.02 || q.lo.z > p.hi.z + 0.02) continue;
			if (touch(p, q, 0.02)) up[x] = y;
		}
	}
	struct G { V lo{1e9, 1e9, 1e9}, hi{-1e9, -1e9, -1e9}; double area = 0; bool stands = false; double gap = 1e9; float c[3]; double most = 0; };
	map<int, G> held;
	for (auto &t : f) {
		G &g = held[root(t.part)];
		g.area += t.area;
		if (t.area > g.most) { g.most = t.area; for (int k = 0; k < 3; k++) g.c[k] = min(1.f, t.c[k]); }
		g.lo = {min(g.lo.x, t.lo.x), min(g.lo.y, t.lo.y), min(g.lo.z, t.lo.z)}; g.hi = {max(g.hi.x, t.hi.x), max(g.hi.y, t.hi.y), max(g.hi.z, t.hi.z)};
		if (t.flies) g.stands = true;
		if (!g.stands) for (int k = 0; k < 4; k++) {
			V p = k < 3 ? t.p[k] : (t.p[0] + t.p[1] + t.p[2]) * (1 / 3.0);
			if (fabs(p.x) > half + 1 || fabs(p.z) > half + 1) { g.stands = true; break; } // beyond the land nothing is known
			double gap = p.y - high(p.x, p.z);
			g.gap = min(g.gap, gap);
			if (gap < 0.05) { g.stands = true; break; }
		}
	}
	vector<G> loose;
	for (auto &g : held) if (!g.second.stands && g.second.area > 0.002) loose.push_back(g.second);
	sort(loose.begin(), loose.end(), [](const G &p, const G &q) { return p.area > q.area; });
	printf("FLOATS %zu things\n", loose.size());
	for (auto &g : loose) printf("  floats %.2f m2, %.2f x %.2f x %.2f, %.2f m over the land, at (%.2f, %.2f, %.2f) #%02x%02x%02x\n", g.area, g.hi.x - g.lo.x, g.hi.y - g.lo.y, g.hi.z - g.lo.z, g.gap,
		(g.lo.x + g.hi.x) / 2, (g.lo.y + g.hi.y) / 2, (g.lo.z + g.hi.z) / 2, (int)(g.c[0] * 255), (int)(g.c[1] * 255), (int)(g.c[2] * 255));
}
