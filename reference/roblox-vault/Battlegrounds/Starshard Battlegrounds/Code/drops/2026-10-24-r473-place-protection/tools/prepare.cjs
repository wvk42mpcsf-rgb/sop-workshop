// Author: Lead Dev's Codex. Candidate output only; fail on changed boot preamble.
const fs = require('node:fs'), path = require('node:path'), crypto = require('node:crypto');
function patch(s) {
  if (!s.startsWith('--!strict\n') || s.includes('Protection.BootGate')) throw Error('unexpected boot preamble');
  return s.replace('--!strict\n', '--!strict\n-- R473: deny before requiring services (some require Net and attach handlers).\nif not require(script.Parent.Protection.BootGate).allow() then\n\tscript:SetAttribute("BootOk", false)\n\tscript:SetAttribute("PlaceProtectionDenied", true)\n\treturn\nend\n');
}
function settings(s) {
  if (s.includes('R473_CREDIT')) throw Error('already patched settings');
  const once = (a,b) => { if (s.split(a).length !== 2) throw Error('settings context drift: '+a); s=s.replace(a,b); };
  once('\tlocal function refreshAll()', `\t-- R473_CREDIT: final scrolling row; never covers combat controls.
\tlocal creditFrame = Instance.new("Frame")
\tcreditFrame.Name = "OwnerCreditRow"
\tcreditFrame.BackgroundTransparency = 1
\tcreditFrame.Parent = scroll
\tlocal unmountCredit = require(script.Parent.OwnerCredit).mount(creditFrame)
\tgui.Destroying:Connect(unmountCredit)
\tlocal function creditVisible(): boolean
\t\treturn type(game:GetService("ReplicatedStorage"):GetAttribute("StarshardOwnerCredit")) == "string"
\tend
\tlocal function refreshAll()`);
  once('HudLayout.settingsPanel(size.X, size.Y, #rows + 1)', 'HudLayout.settingsPanel(size.X, size.Y, #rows + 1 + (if creditVisible() then 1 else 0))');
  once('\t\tlocal textRoom = if plan.stacked', `\t\tcreditFrame.Visible = creditVisible()
\t\tcreditFrame.Position = UDim2.fromOffset(0, 8 + (#rows + 1) * (plan.rowH + 8))
\t\tcreditFrame.Size = UDim2.new(1, -8, 0, plan.rowH)
\t\tlocal textRoom = if plan.stacked`);
  once('\tgui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)', '\tlocal creditChanged = game:GetService("ReplicatedStorage"):GetAttributeChangedSignal("StarshardOwnerCredit"):Connect(applyLayout)\n\tgui.Destroying:Connect(function() creditChanged:Disconnect() end)\n\tgui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)');
  return s;
}
module.exports = {patch, settings};
if (require.main === module) {
  const input = fs.readFileSync(process.argv[2]);
  const expected = process.argv[3];
  const hash = b => crypto.createHash('sha256').update(b).digest('hex');
  if (!expected || hash(input) !== expected) throw Error('usage: prepare.cjs MAIN_SERVER_FILE EXACT_SHA256');
  const output = patch(input.toString('utf8').replace(/\r\n/g,'\n'));
  const root = path.resolve(__dirname, '..');
  fs.mkdirSync(path.join(root,'candidate/src/server'),{recursive:true});
  fs.writeFileSync(path.join(root,'candidate/src/server/Main.server.luau'),output);
  fs.writeFileSync(path.join(root,'provenance.json'),JSON.stringify({inputSha256:hash(input),outputSha256:hash(output),runtime:'NOT RUN'},null,2)+'\n');
  if (process.argv[4]) {
    const bytes=fs.readFileSync(process.argv[4]);
    if (hash(bytes)!==process.argv[5]) throw Error('Settings SHA mismatch');
    fs.mkdirSync(path.join(root,'candidate/src/client/UI'),{recursive:true});
    fs.writeFileSync(path.join(root,'candidate/src/client/UI/Settings.luau'),settings(bytes.toString('utf8').replace(/\r\n/g,'\n')));
  }
}
