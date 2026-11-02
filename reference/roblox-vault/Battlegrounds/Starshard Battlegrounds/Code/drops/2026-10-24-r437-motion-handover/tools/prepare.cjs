// Author: Lead Dev's Codex. Deterministic exact-master proposal builder.
const fs=require('fs'),path=require('path'),crypto=require('crypto');
const root=path.resolve(__dirname,'..'), mirror=path.resolve(root,'../../Mirror');
const sha=s=>crypto.createHash('sha256').update(s).digest('hex');
const manifest=fs.readFileSync(path.join(mirror,'MANIFEST.txt'),'utf8');
if(!manifest.includes('5c8a07877468c53251211f2553d3f3a2988aa442'))throw Error('wrong master');
const receipt={base:'5c8a07877468c53251211f2553d3f3a2988aa442',author:"Lead Dev's Codex",files:{}};
let diff='';
function edit(file,transform){
 const raw=fs.readFileSync(path.join(mirror,file));
 const row=manifest.split(/\r?\n/).find(l=>l.slice(66)===file);
 if(!row||row.slice(0,64)!==sha(raw))throw Error('manifest mismatch '+file);
 const before=raw.toString('utf8').replace(/\r\n/g,'\n'),after=transform(before);
 for(const [folder,value] of [['reference',before],['proposal',after]]){
  const dest=path.join(root,folder,file);fs.mkdirSync(path.dirname(dest),{recursive:true});fs.writeFileSync(dest,value);
 }
 receipt.files[file]={rawMasterSha256:sha(raw),preimageSha256:sha(before),postimageSha256:sha(after)};
 const a=before.trimEnd().split('\n'),b=after.trimEnd().split('\n');
 diff+=`diff --git a/${file} b/${file}\n--- a/${file}\n+++ b/${file}\n@@ -1,${a.length} +1,${b.length} @@\n`+a.map(s=>'-'+s+'\n').join('')+b.map(s=>'+'+s+'\n').join('');
}
function replace(s,a,b){if(s.split(a).length!==2)throw Error('ambiguous replacement '+a);return s.replace(a,b);}
edit('src/shared/Config.luau',s=>replace(s,'\tFeel = {','\tFeel = {\n\t\t-- R437: interrupt the single owned movement constraint; private acceptance required.\n\t\tMotionHandover = { Enabled = false },'));
edit('src/client/Controllers/Motion.luau',s=>{
 s=replace(s,'local predictedRoot: BasePart? = nil',`local predictedRoot: BasePart? = nil
-- R437: this controller's one active drive, including authoritative lunges.
-- Interrupted cleanup never caps velocity: the incoming knockback owns that velocity.
local activeStop: ((boolean?) -> ())? = nil
local function stopDrive()
	local stop = activeStop
	if stop then
		stop(true)
	end
end
local function handoverEnabled(): boolean
	return Config.Feel.MotionHandover.Enabled
end`);
 s=replace(s,'): LinearVelocity\n\tlocal attachment','): LinearVelocity\n\tif handoverEnabled() then\n\t\tstopDrive()\n\tend\n\tlocal attachment');
 s=replace(s,'\tlocal function finish()','\tlocal function finish(interrupted: boolean?)\n\t\tif activeStop == finish then\n\t\t\tactiveStop = nil\n\t\tend');
 s=replace(s,'\t\t\tif capOnEnd then','\t\t\tif capOnEnd and not interrupted then');
 s=replace(s,'\tlocal flat = Vector3.new(velocity.X, 0, velocity.Z)','\tif handoverEnabled() then\n\t\tactiveStop = finish\n\tend\n\tlocal flat = Vector3.new(velocity.X, 0, velocity.Z)');
 s=replace(s,'\tNet.Knockback.On(function(data)\n','\tNet.Knockback.On(function(data)\n\t\tif handoverEnabled() then\n\t\t\tstopDrive()\n\t\tend\n');
 s=replace(s,'\t\t\thumanoid.Died:Connect(releasePrediction)',`\t\t\thumanoid.Died:Connect(function()
				-- A late death callback from an obsolete rig must not stop the new rig.
				if handoverEnabled() then
					if player.Character ~= character then
						return
					end
					stopDrive()
				end
				releasePrediction()
			end)`);
 s=replace(s,'\tplayer.CharacterAdded:Connect(function(character)\n\t\treleasePrediction()',`\tplayer.CharacterRemoving:Connect(function(character)
		if handoverEnabled() and player.Character == character then
			stopDrive()
		end
	end)
	player.CharacterAdded:Connect(function(character)
		if handoverEnabled() then
			stopDrive()
		end
		releasePrediction()`);
 return s;
});
fs.writeFileSync(path.join(root,'motion-handover.diff'),diff);
fs.writeFileSync(path.join(root,'provenance.json'),JSON.stringify(receipt,null,2)+'\n');
console.log('Prepared two-file flag-OFF movement proposal');
