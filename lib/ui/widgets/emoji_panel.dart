// Clavier d'émojis intégré (sans dépendance) : catégories, récents, insertion
// à la position du curseur.

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<String> _split(String s) =>
    s.split(' ').where((e) => e.isNotEmpty).toList();

/// (icône, liste) par catégorie.
final kEmojiCategories = <(IconData, List<String>)>[
  (
    Icons.emoji_emotions_outlined,
    _split(
        '😀 😃 😄 😁 😆 😅 😂 🤣 🥲 😊 😇 🙂 🙃 😉 😌 😍 🥰 😘 😗 😙 😚 😋 😛 😝 😜 🤪 🤨 🧐 🤓 😎 🥸 🤩 🥳 😏 😒 😞 😔 😟 😕 🙁 😣 😖 😫 😩 🥺 😢 😭 😤 😠 😡 🤬 🤯 😳 🥵 🥶 😱 😨 😰 😥 😓 🤗 🤔 🫡 🤭 🫢 🤫 🤥 😶 😐 😑 😬 🙄 😯 😦 😧 😮 😲 🥱 😴 🤤 😪 😵 🤐 🥴 🤢 🤮 🤧 😷 🤒 🤕 🤑 🤠 😈 👿 👻 💀 🤖 👽 💩'),
  ),
  (
    Icons.waving_hand_outlined,
    _split(
        '👋 🤚 🖐️ ✋ 🖖 👌 🤌 🤏 ✌️ 🤞 🫰 🤟 🤘 🤙 👈 👉 👆 👇 ☝️ 👍 👎 ✊ 👊 🤛 🤜 👏 🙌 🫶 👐 🤲 🤝 🙏 ✍️ 💪 🦾 👀 🧠 👶 🧒 👦 👧 🧑 👨 👩 🧔 👴 👵 🧕 👮 👷 💂 🕵️ 🧑‍🔧 🧑‍💼 🧑‍🎓 🙋 🙆 🙅 🤷 🤦 🏃 🚶 💃 🕺 👪'),
  ),
  (
    Icons.favorite_border,
    _split(
        '❤️ 🧡 💛 💚 💙 💜 🖤 🤍 🤎 💔 ❣️ 💕 💞 💓 💗 💖 💘 💝 💯 ✅ ☑️ ✔️ ❌ ❎ ⭕ 🛑 ⛔ 🚫 ⚠️ ❗ ❓ ‼️ ⁉️ 💤 💬 💭 🔥 ✨ ⭐ 🌟 💫 🎉 🎊 🎁 🏆 🥇 🔔 📣 💡 🔒 🔑 🆗 🆕 🆓 🔝 ♻️'),
  ),
  (
    Icons.directions_car_outlined,
    _split(
        '🚗 🚙 🚕 🚓 🏎️ 🚐 🛻 🚚 🚛 🚜 🚌 🚎 🚑 🚒 🏍️ 🛵 🚲 🛴 🚨 🚥 🚦 🛑 ⛽ 🔧 🔩 🪛 🛠️ ⚙️ 🧰 🔋 🪫 🛞 🚧 🅿️ 🛣️ 🗺️ 📍 🧭 ✈️ 🚆 🚇 🚢 ⛴️ 🏁 🚘 🚖 🔑 🧾 💳 💵 💰 📄 📑 📷 📸 🎥 📱 ☎️ 📞'),
  ),
  (
    Icons.lunch_dining_outlined,
    _split(
        '☕ 🍵 🧃 🥤 🧋 🍕 🍔 🍟 🌭 🥪 🌮 🌯 🥙 🧆 🥗 🍝 🍜 🍲 🍛 🍣 🍗 🍖 🥩 🍳 🥚 🧀 🥖 🥐 🍞 🥯 🥞 🧇 🍰 🎂 🧁 🍩 🍪 🍫 🍬 🍭 🍦 🍨 🍉 🍇 🍓 🍒 🍑 🍍 🥭 🍌 🍋 🍊 🍎 🍏 🍐 🥝 🫒 🌴 🌵 ☀️ 🌙 ⛅ 🌧️ ❄️ 🌈'),
  ),
  (
    Icons.flag_outlined,
    _split(
        '🇩🇿 🇲🇦 🇹🇳 🇱🇾 🇪🇬 🇲🇷 🇸🇦 🇦🇪 🇶🇦 🇫🇷 🇩🇪 🇮🇹 🇪🇸 🇧🇪 🇨🇭 🇬🇧 🇺🇸 🇨🇦 🇹🇷 🇨🇳 🇯🇵 🇰🇷 🇧🇷 🏳️ 🏴 🏁 ⚽ 🏀 🏐 🎾 🏓 🥅 🎮 🎲 🎯 🎵 🎶 🎤 🎧'),
  ),
];

/// Panneau d'émojis à placer sous le champ de saisie.
class EmojiPanel extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback? onChanged;
  final double height;
  const EmojiPanel(
      {super.key, required this.controller, this.onChanged, this.height = 280});

  @override
  State<EmojiPanel> createState() => _EmojiPanelState();
}

class _EmojiPanelState extends State<EmojiPanel> {
  static const _kRecent = 'emoji_recent';
  List<String> _recent = const [];
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      final r = p.getStringList(_kRecent) ?? const [];
      if (mounted && r.isNotEmpty) setState(() => _recent = r);
    });
  }

  void _insert(String e) {
    final c = widget.controller;
    final text = c.text;
    final sel = c.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    c.value = TextEditingValue(
      text: text.replaceRange(start, end, e),
      selection: TextSelection.collapsed(offset: start + e.length),
    );
    widget.onChanged?.call();
    final r = [e, ..._recent.where((x) => x != e)].take(32).toList();
    setState(() => _recent = r);
    SharedPreferences.getInstance().then((p) => p.setStringList(_kRecent, r));
  }

  void _backspace() {
    final c = widget.controller;
    final text = c.text;
    final sel = c.selection;
    final end = sel.isValid ? sel.end : text.length;
    if (end <= 0) return;
    if (sel.isValid && sel.start != sel.end) {
      c.value = TextEditingValue(
          text: text.replaceRange(sel.start, sel.end, ''),
          selection: TextSelection.collapsed(offset: sel.start));
    } else {
      final before = text.substring(0, end).characters.skipLast(1).toString();
      c.value = TextEditingValue(
          text: before + text.substring(end),
          selection: TextSelection.collapsed(offset: before.length));
    }
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <(IconData, List<String>)>[
      if (_recent.isNotEmpty) (Icons.history, _recent),
      ...kEmojiCategories,
    ];
    final i = _tab.clamp(0, tabs.length - 1);
    final list = tabs[i].$2;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return SizedBox(
      height: widget.height,
      child: Column(children: [
        Row(children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (var k = 0; k < tabs.length; k++)
                  IconButton(
                    key: Key('emoji-tab-$k'),
                    onPressed: () => setState(() => _tab = k),
                    icon: Icon(tabs[k].$1,
                        color: k == i
                            ? Theme.of(context).colorScheme.primary
                            : muted),
                  ),
              ]),
            ),
          ),
          IconButton(
            key: const Key('emoji-backspace'),
            onPressed: _backspace,
            icon: Icon(Icons.backspace_outlined, color: muted),
          ),
        ]),
        const Divider(height: 1),
        Expanded(
          child: GridView.builder(
            key: ValueKey(i),
            padding: const EdgeInsets.all(6),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 46),
            itemCount: list.length,
            itemBuilder: (_, n) => InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _insert(list[n]),
              child: Center(
                  child: Text(list[n], style: const TextStyle(fontSize: 26))),
            ),
          ),
        ),
      ]),
    );
  }
}
