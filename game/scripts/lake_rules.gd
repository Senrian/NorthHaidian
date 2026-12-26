extends RefCounted
## Offline Apollo releases. Read the packaged defaults, then the last local release.
const BASE := "res://field/apollo.json"
const CACHE := "user://mountain-lake.json"
const LIMITS := {
	"cruiseMps": [1., 6.], "sprintMps": [2., 9.], "reverseMps": [.5, 3.],
	"accelerationMps2": [.5, 5.], "brakeMps2": [1., 10.], "turnDegPerSec": [20., 120.],
	"rudderResponsePerSec": [1., 10.], "weatherDriftMps": [0., .8], "moorRadiusM": [4., 9.],
	"gateRadiusM": [3., 9.], "courseSpacingM": [30., 150.], "bikeGateRadiusM": [3., 8.],
	"recordBonusYuan": [0, 100], "beaconRewardYuan": [1, 500], "shortRewardYuan": [1, 200],
	"longRewardYuan": [1, 500], "wheelRpm": [1., 10.], "noticeSec": [1., 9.], "interactionM": [2., 4.],
	"maxFps": [30, 144],
	"balancedByDefault": [0, 1],
	"lightHeightPx": [432, 1440],
	"balancedHeightPx": [540, 2160],
	"highHeightPx": [720, 4320],
	"lightFarM": [1000.0, 5500.0],
	"balancedFarM": [1500.0, 6200.0],
	"highFarM": [2000.0, 8000.0],
	"lightShadowM": [48.0, 160.0],
	"balancedShadowM": [70.0, 280.0],
	"highShadowM": [120.0, 400.0],
	"lightMeshLodPx": [1.0, 6.0],
	"balancedMeshLodPx": [1.0, 5.0],
	"highMeshLodPx": [0.5, 4.0],
	"crownDetailM": [40.0, 110.0],
	"crownFarM": [190.0, 560.0],
	"reedsExtraM": [5.0, 50.0],
	"mirrorIntervalMs": [16.0, 200.0],
	"balancedMirrorIntervalMs": [32.0, 240.0],
	"boatDrawM": [25.0, 95.0],
	"jettyDrawM": [315.0, 760.0],
	"pierLabelM": [28.0, 115.0],
	"windChimeHz": [0.1, 2.0],
	"lampSwingHz": [0.2, 2.0],
	"oarBaseHz": [0.1, 0.4],
	"oarGainPerM": [0.05, 0.2],
	"lightGrassM": [12.0, 30.0],
	"balancedGrassM": [12.0, 30.0],
	"highGrassM": [12.0, 30.0]
}

static func read(cache := CACHE) -> Dictionary:
	var values := {}
	for path in [BASE, cache]:
		if not FileAccess.file_exists(path): continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) != OK: continue
		var release = json.data
		if not release is Dictionary or release.get("appId") != "NorthHaidian" or release.get("namespaceName") != "mountain-lake": continue
		var items = release.get("configurations")
		if not items is Dictionary: continue
		for k in LIMITS:
			var raw := str(items.get(k, ""))
			if not raw.is_valid_float(): continue
			var value := raw.to_float()
			var range_ : Array = LIMITS[k]
			if is_finite(value) and value >= range_[0] and value <= range_[1]:
				values[k] = roundi(value) if range_[0] is int else value
	values.sprintMps = maxf(values.cruiseMps, values.sprintMps)
	return values
