// Godot writes one list of orientations for the iPhone and the iPad. The game is portrait only on the iPhone and turns
// freely on the iPad (TAD v0.15 section 2), so this limits the iPhone list in the exported Xcode project.
// Run: node tools/ios/finish-xcode-project.cjs <...-Info.plist>
const fs = require('node:fs');

function limitPhoneToPortrait(plist) {
  const lists = [...plist.matchAll(/<key>(UISupportedInterfaceOrientations(?:~ipad)?)<\/key>\s*<array>([\s\S]*?)<\/array>/g)];
  const phone = lists.filter(list => list[1] === 'UISupportedInterfaceOrientations');
  const pad = lists.filter(list => list[1] === 'UISupportedInterfaceOrientations~ipad');
  if (phone.length !== 1 || pad.length !== 1) throw new Error('Expected one iPhone and one iPad orientation list in the Info.plist.');
  if ((pad[0][2].match(/<string>/g) || []).length !== 4) throw new Error('The iPad must support all four orientations.');
  return plist.replace(phone[0][0],
    '<key>UISupportedInterfaceOrientations</key>\n\t<array>\n\t\t<string>UIInterfaceOrientationPortrait</string>\n\t</array>');
}

if (require.main === module) {
  const [file] = process.argv.slice(2);
  if (!file) {
    console.error('Usage: node tools/ios/finish-xcode-project.cjs <Info.plist>');
    process.exit(2);
  }
  fs.writeFileSync(file, limitPhoneToPortrait(fs.readFileSync(file, 'utf8')));
  console.log('iPhone: portrait only; iPad: all orientations');
}

module.exports = { limitPhoneToPortrait };
