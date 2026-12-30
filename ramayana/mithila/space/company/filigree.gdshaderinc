// Facets narrower than a pixel should read as continuous metal, even
// when dynamic resolution is active. Retain the bright core of large gems.
vec3 jewellery_finish(vec3 radiance, vec3 n, float alloy) {
	float spread = length(fwidth(n));
	float fine = smoothstep(.27,1.52,spread);
	vec3 c = max(radiance,vec3(0.));
	float peak = max(c.r,max(c.g,c.b));
	float roll = max(peak-.604,0.);
	float resolved = min(.604,peak) + roll/(1.+2.59*roll);
	c *= (resolved+.001)/(peak+.001);
	vec3 hue = vec3(.718,.487,.229);
	c = mix(c, hue*(.589+.335*resolved), fine*alloy*.57);
	return c * mix(1.,.872,fine);
}
