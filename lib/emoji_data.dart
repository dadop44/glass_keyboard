/// Emoji grouped by category (space separated, Emoji 12 or older for wide support).
class EmojiCategory {
  const EmojiCategory(this.icon, this.name, this.data);
  final String icon;
  final String name;
  final String data;
  List<String> get items => data.split(' ').where((e) => e.isNotEmpty).toList();
}

const List<EmojiCategory> emojiCategories = [
  EmojiCategory('😀', 'Mặt cười',
      '😀 😃 😄 😁 😆 😅 🤣 😂 🙂 🙃 😉 😊 😇 🥰 😍 🤩 😘 😗 😚 😙 😋 😛 😜 🤪 😝 🤑 🤗 🤭 🤫 🤔 🤐 🤨 😐 😑 😶 😏 😒 🙄 😬 😌 😔 😪 🤤 😴 😷 🤒 🤕 🤢 🤮 🤧 🥵 🥶 🥴 😵 🤯 🤠 🥳 😎 🤓 🧐 😕 😟 🙁 😮 😯 😲 😳 🥺 😦 😧 😨 😰 😥 😢 😭 😱 😖 😣 😞 😓 😩 😫 🥱 😤 😡 😠 🤬 😈 👿 💀 💩 🤡 👻 👽 🤖 😺 😸 😹 😻 😼 😽 🙀 😿 😾'),
  EmojiCategory('👍', 'Cử chỉ',
      '👍 👎 👌 ✌️ 🤞 🤟 🤘 🤙 👈 👉 👆 👇 ☝️ ✋ 🤚 🖐️ 🖖 👋 🤏 💪 🙏 🤝 👏 🙌 👐 🤲 ✍️ 🤳 💅 👀 👅 👄 🧠 🦷 👂 👃 🙈 🙉 🙊 🙋 🙆 🙅 🤦 🤷 💁 🙇'),
  EmojiCategory('❤️', 'Trái tim',
      '❤️ 🧡 💛 💚 💙 💜 🖤 🤍 🤎 💔 ❣️ 💕 💞 💓 💗 💖 💘 💝 💟 ♥️ 💋 💌 💐 🌹 🥀 🌷 🌸 🌺 🌻 💯 🔥 ✨ ⭐ 🌟 💫 💥 🎉 🎊 🎁 🎈'),
  EmojiCategory('🐶', 'Động vật',
      '🐶 🐱 🐭 🐹 🐰 🦊 🐻 🐼 🐨 🐯 🦁 🐮 🐷 🐸 🐵 🐔 🐧 🐦 🐤 🦆 🦅 🦉 🐺 🐗 🐴 🦄 🐝 🐛 🦋 🐌 🐞 🐜 🐢 🐍 🦎 🐙 🦑 🦀 🐠 🐟 🐬 🐳 🐋 🦈 🐘 🦒 🐒 🐕 🐈 🐓 🌳 🌲 🌴 🌵 🍀 🌿 🍃'),
  EmojiCategory('🍔', 'Đồ ăn',
      '🍎 🍊 🍋 🍌 🍉 🍇 🍓 🍈 🍒 🍑 🥭 🍍 🥥 🥝 🍅 🥑 🍆 🥔 🥕 🌽 🌶️ 🥒 🥦 🍄 🥜 🍞 🥐 🥖 🥞 🧀 🍖 🍗 🥩 🥓 🍔 🍟 🍕 🌭 🥪 🌮 🌯 🍜 🍝 🍣 🍱 🍤 🍙 🍚 🍛 🍲 🍦 🍩 🍪 🎂 🍰 🍫 🍬 🍭 ☕ 🍵 🥛 🍺 🍻 🥂 🍷 🥤'),
  EmojiCategory('⚽', 'Hoạt động',
      '⚽ 🏀 🏈 ⚾ 🎾 🏐 🏉 🎱 🏓 🏸 🥊 🥋 ⛳ 🎣 🎮 🎯 🎲 🧩 🎵 🎶 🎤 🎧 🎸 🎹 🥁 🎬 🎨 📚 🏆 🥇 🥈 🥉 🏅 🎖️'),
  EmojiCategory('🚗', 'Du lịch',
      '🚗 🚕 🚌 🚎 🏎️ 🚓 🚑 🚒 🚚 🚲 🛵 🏍️ ✈️ 🚀 🚁 ⛵ 🚢 🚂 🚇 🏠 🏢 🏥 🏫 🏦 🏨 🏖️ 🏝️ 🌋 🗻 🌅 🌃 🌉 🌈 ☀️ 🌤️ ⛅ ☁️ 🌧️ ⛈️ ❄️ 🌙 🌍'),
  EmojiCategory('💡', 'Đồ vật',
      '📱 💻 ⌨️ 🖥️ 📷 📺 📞 ☎️ 🔋 💡 🔦 📌 📎 ✏️ 📝 📅 ⏰ ⌛ 🔔 🔑 🔒 🔓 💰 💳 💎 📦 ✉️ 📧 🧸 🛒 🧳 👕 👗 👟 👑 💄 ⌚ 🕶️'),
  EmojiCategory('🔣', 'Ký hiệu',
      '✅ ❌ ⭕ ❗ ❓ ‼️ ⚠️ 🆗 🆒 🆕 🆙 ➕ ➖ ➗ ✖️ ✔️ ➡️ ⬅️ ⬆️ ⬇️ ↩️ 🔴 🟠 🟡 🟢 🔵 🟣 ⚫ ⚪ ♻️ 🔊 🔇 🇻🇳 🇺🇸 🇬🇧 🇯🇵 🇰🇷 🇨🇳 🇫🇷 🇩🇪'),
];
