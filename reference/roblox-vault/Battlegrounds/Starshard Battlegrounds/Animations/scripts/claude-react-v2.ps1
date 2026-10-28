param([string]$Out)
# Builds Claude react v2 clips as R15 KeyframeSequence .rbxmx (baked 60 fps, Linear poses, like claude-react-v1).
# Pose values: joint = @(rx, ry, rz [deg], px, py, pz [studs]); CFrame = CFrame.new(p) * CFrame.Angles(rx, ry, rz).
$ErrorActionPreference = 'Stop'
$inv = [Globalization.CultureInfo]::InvariantCulture
$Parent = [ordered]@{
	LowerTorso = 'HumanoidRootPart'; UpperTorso = 'LowerTorso'; Head = 'UpperTorso'
	LeftUpperArm = 'UpperTorso'; LeftLowerArm = 'LeftUpperArm'; LeftHand = 'LeftLowerArm'
	RightUpperArm = 'UpperTorso'; RightLowerArm = 'RightUpperArm'; RightHand = 'RightLowerArm'
	LeftUpperLeg = 'LowerTorso'; LeftLowerLeg = 'LeftUpperLeg'; LeftFoot = 'LeftLowerLeg'
	RightUpperLeg = 'LowerTorso'; RightLowerLeg = 'RightUpperLeg'; RightFoot = 'RightLowerLeg'
}
$script:ref = 0x3000
function NextRef { $script:ref++; 'RBX{0:X8}' -f $script:ref }
function F([double]$v) { $v.ToString('F5', $inv) }

function CF([double[]]$v) {
	$d = [Math]::PI / 180
	$cx = [Math]::Cos($v[0] * $d); $sx = [Math]::Sin($v[0] * $d)
	$cy = [Math]::Cos($v[1] * $d); $sy = [Math]::Sin($v[1] * $d)
	$cz = [Math]::Cos($v[2] * $d); $sz = [Math]::Sin($v[2] * $d)
	$m = @(($cy * $cz), (-$cy * $sz), $sy,
		($cx * $sz + $sx * $sy * $cz), ($cx * $cz - $sx * $sy * $sz), (-$sx * $cy),
		($sx * $sz - $cx * $sy * $cz), ($sx * $cz + $cx * $sy * $sz), ($cx * $cy))
	$n = 'R00', 'R01', 'R02', 'R10', 'R11', 'R12', 'R20', 'R21', 'R22'
	$s = "<CoordinateFrame name=`"CFrame`"><X>$(F $v[3])</X><Y>$(F $v[4])</Y><Z>$(F $v[5])</Z>"
	for ($i = 0; $i -lt 9; $i++) { $s += "<$($n[$i])>$(F $m[$i])</$($n[$i])>" }
	$s + '</CoordinateFrame>'
}

function Joint($key, [string]$j) {
	$v = $key[$j]
	if ($null -eq $v) { $v = @(0, 0, 0, 0, 0, 0) }
	$v = [double[]]@($v + @(0, 0, 0, 0, 0, 0))[0..5]
	$v
}

# Grounded clips keep each foot level: Foot rx = -(hip rx + knee rx), so the toe never dips below rest.
function LevelFeet($key) {
	foreach ($side in 'Left', 'Right') {
		if ($null -eq $key["${side}Foot"]) {
			$h = (Joint $key "${side}UpperLeg")[0]; $k = (Joint $key "${side}LowerLeg")[0]
			$key["${side}Foot"] = @(-($h + $k), 0, 0)
		}
	}
	$key
}

function Sample($keys, [double]$t, [string]$j) {
	for ($i = 0; $i -lt $keys.Count - 1; $i++) {
		$a = $keys[$i]; $b = $keys[$i + 1]
		if ($t -le $b.t + 1e-9) {
			$u = if ($b.t -gt $a.t) { ($t - $a.t) / ($b.t - $a.t) } else { 1 }
			$u = $u * $u * (3 - 2 * $u) # smoothstep between authored keys
			$va = Joint $a.pose $j; $vb = Joint $b.pose $j
			return [double[]](0..5 | ForEach-Object { $va[$_] + ($vb[$_] - $va[$_]) * $u })
		}
	}
	Joint $keys[-1].pose $j
}

function Build($clip) {
	if ($clip.grounded) { foreach ($k in $clip.keys) { $k.pose = LevelFeet $k.pose } }
	$len = $clip.keys[-1].t
	$frames = [int][Math]::Round($len * 60)
	$sb = [Text.StringBuilder]::new()
	[void]$sb.Append("<roblox xmlns:xmime=`"http://www.w3.org/2005/05/xmlmime`" version=`"4`"><Item class=`"KeyframeSequence`" referent=`"$(NextRef)`"><Properties><string name=`"Name`">$($clip.name)</string><bool name=`"Loop`">$(if ($clip.loop) { 'true' } else { 'false' })</bool><token name=`"Priority`">$($clip.priority)</token><float name=`"AuthoredHipHeight`">2</float></Properties>")
	$times = @(0..$frames | ForEach-Object { [Math]::Round($_ / 60, 5) })
	$times += [Math]::Round($len, 5) # the exact end, when the length isn't a whole 60 fps frame
	foreach ($m in $clip.markers.Keys) { $times += [double]$clip.markers[$m] }
	$times = $times | Sort-Object -Unique
	foreach ($t in $times) {
		[void]$sb.Append("<Item class=`"Keyframe`" referent=`"$(NextRef)`"><Properties><string name=`"Name`">Keyframe</string><float name=`"Time`">$(F $t)</float></Properties>")
		foreach ($m in $clip.markers.Keys) {
			if ([Math]::Abs([double]$clip.markers[$m] - $t) -lt 1e-6) {
				[void]$sb.Append("<Item class=`"KeyframeMarker`" referent=`"$(NextRef)`"><Properties><string name=`"Name`">$m</string><string name=`"Value`"></string></Properties></Item>")
			}
		}
		[void]$sb.Append("<Item class=`"Pose`" referent=`"$(NextRef)`"><Properties><string name=`"Name`">HumanoidRootPart</string>$(CF @(0,0,0,0,0,0))<token name=`"EasingDirection`">0</token><token name=`"EasingStyle`">0</token><float name=`"Weight`">0</float></Properties>")
		# Nest children depth-first in the R15 tree.
		$emit = $null
		$emit = {
			param($parentName)
			foreach ($j in $Parent.Keys) {
				if ($Parent[$j] -ne $parentName) { continue }
				$v = Sample $clip.keys $t $j
				[void]$sb.Append("<Item class=`"Pose`" referent=`"$(NextRef)`"><Properties><string name=`"Name`">$j</string>$(CF $v)<token name=`"EasingDirection`">0</token><token name=`"EasingStyle`">0</token><float name=`"Weight`">1</float></Properties>")
				& $emit $j
				[void]$sb.Append('</Item>')
			}
		}
		& $emit 'HumanoidRootPart'
		[void]$sb.Append('</Item></Item>')
	}
	[void]$sb.Append('</Item></roblox>')
	$path = Join-Path $Out "$($clip.name).rbxmx"
	[IO.File]::WriteAllText($path, $sb.ToString(), [Text.UTF8Encoding]::new($false))
	"built $($clip.name): $len s, $($times.Count) keyframes, loop=$($clip.loop)"
}

function K([double]$t, $pose) { @{ t = $t; pose = $pose } }

# Priority tokens: Action = 2, Action2 = 3 (same as claude-react-v1).
$guard = @{ RightUpperArm = @(80, 0, -25); RightLowerArm = @(100); LeftUpperArm = @(80, 0, 25); LeftLowerArm = @(100); UpperTorso = @(-8); Head = @(-5) }
$clips = @(
	# Guard break: Config.Shield.GuardBreakStun = 1.0 s. Guard shatters open, big overshoot back, then a dazed slump and sway.
	@{ name = 'SSB_React_GuardBreak'; priority = 3; loop = $false; grounded = $true; markers = [ordered]@{ Impact = 0.0; Recover = 0.85 }; keys = @(
			(K 0.00 $guard),
			(K 0.07 @{ RightUpperArm = @(150, 0, 70); RightLowerArm = @(25); LeftUpperArm = @(150, 0, -70); LeftLowerArm = @(25); UpperTorso = @(22); Head = @(25); LowerTorso = @(0, 0, 0, 0, 0, 0.12); RightUpperLeg = @(14); RightLowerLeg = @(-18); LeftUpperLeg = @(-10); LeftLowerLeg = @(-6) }),
			(K 0.16 @{ RightUpperArm = @(135, 0, 80); RightLowerArm = @(20); LeftUpperArm = @(140, 0, -75); LeftLowerArm = @(22); UpperTorso = @(26, 8, 0); Head = @(30, 0, 6); LowerTorso = @(0, 0, 0, 0, 0, 0.12); RightUpperLeg = @(14); RightLowerLeg = @(-18); LeftUpperLeg = @(-10); LeftLowerLeg = @(-6) }),
			(K 0.32 @{ RightUpperArm = @(10, 0, 12); RightLowerArm = @(20); LeftUpperArm = @(14, 0, -10); LeftLowerArm = @(25); UpperTorso = @(-14, 6, 4); Head = @(-22, 0, 8); RightUpperLeg = @(10); RightLowerLeg = @(-12); LeftUpperLeg = @(-8); LeftLowerLeg = @(-6) }),
			(K 0.55 @{ RightUpperArm = @(4, 0, 10); RightLowerArm = @(18); LeftUpperArm = @(18, 0, -12); LeftLowerArm = @(25); UpperTorso = @(-16, -6, -4); Head = @(-18, 0, -10); RightUpperLeg = @(10); RightLowerLeg = @(-12); LeftUpperLeg = @(-8); LeftLowerLeg = @(-6) }),
			(K 0.78 @{ RightUpperArm = @(8, 0, 10); RightLowerArm = @(15); LeftUpperArm = @(10, 0, -10); LeftLowerArm = @(18); UpperTorso = @(-12, 4, 3); Head = @(-14, 0, 6); RightUpperLeg = @(6); RightLowerLeg = @(-8); LeftUpperLeg = @(-4); LeftLowerLeg = @(-4) }),
			(K 1.00 @{})
		)
	},
	# Light hit from the front (M1 1-3 to the chest): same 0.27 s shape as the v1 side reacts.
	@{ name = 'SSB_React_Light_Front'; priority = 3; loop = $false; grounded = $true; markers = [ordered]@{}; keys = @(
			(K 0.000 @{}),
			(K 0.033 @{ UpperTorso = @(16); Head = @(22); LowerTorso = @(0, 0, 0, 0, 0, 0.12); RightUpperArm = @(18, 0, 10); LeftUpperArm = @(18, 0, -10); RightLowerArm = @(25); LeftLowerArm = @(25); RightUpperLeg = @(6); RightLowerLeg = @(-8) }),
			(K 0.080 @{ UpperTorso = @(12, 0, -3); Head = @(15, 0, -4); LowerTorso = @(0, 0, 0, 0, 0, 0.08); RightUpperArm = @(14, 0, 8); LeftUpperArm = @(14, 0, -8); RightLowerArm = @(20); LeftLowerArm = @(20); RightUpperLeg = @(5); RightLowerLeg = @(-7) }),
			(K 0.170 @{ UpperTorso = @(4); Head = @(5); RightUpperArm = @(6, 0, 4); LeftUpperArm = @(6, 0, -4); RightLowerArm = @(8); LeftLowerArm = @(8) }),
			(K 0.270 @{})
		)
	},
	# Airborne knockback (launcher / finisher victims before landing or ragdoll): arched back, limbs trailing. Loops.
	@{ name = 'SSB_React_Knockback_Air'; priority = 3; loop = $true; grounded = $false; markers = [ordered]@{}; keys = @(
			(K 0.00 @{ LowerTorso = @(28); UpperTorso = @(18); Head = @(20); RightUpperArm = @(120, 0, 30); RightLowerArm = @(20); LeftUpperArm = @(115, 0, -35); LeftLowerArm = @(25); RightUpperLeg = @(45); RightLowerLeg = @(-35); LeftUpperLeg = @(30); LeftLowerLeg = @(-50) }),
			(K 0.25 @{ LowerTorso = @(32, 0, 6); UpperTorso = @(22, 0, -4); Head = @(16, 0, 4); RightUpperArm = @(130, 0, 40); RightLowerArm = @(15); LeftUpperArm = @(108, 0, -28); LeftLowerArm = @(30); RightUpperLeg = @(38); RightLowerLeg = @(-45); LeftUpperLeg = @(40); LeftLowerLeg = @(-35) }),
			(K 0.50 @{ LowerTorso = @(28); UpperTorso = @(18); Head = @(20); RightUpperArm = @(120, 0, 30); RightLowerArm = @(20); LeftUpperArm = @(115, 0, -35); LeftLowerArm = @(25); RightUpperLeg = @(45); RightLowerLeg = @(-35); LeftUpperLeg = @(30); LeftLowerLeg = @(-50) })
		)
	}
)
New-Item -ItemType Directory -Force $Out | Out-Null
foreach ($c in $clips) { Build $c }
