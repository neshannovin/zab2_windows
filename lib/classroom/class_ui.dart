import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../core/platform.dart';
import '../core/store.dart';
import '../ui/common.dart';
import '../ui/mailbox.dart';
import 'board.dart';
import 'class_service.dart';
import 'live_tools.dart';
import 'teacher_ui.dart';

class ClassLobby extends StatefulWidget {
  const ClassLobby({super.key});
  @override
  State<ClassLobby> createState() => _ClassLobbyState();
}

class _ClassLobbyState extends State<ClassLobby> {
  final nameCtrl = TextEditingController(text: Store.name);
  final codeCtrl = TextEditingController();
  String? notice;
  bool loadingNotice = true;

  @override
  void initState() {
    super.initState();
    _loadNotice();
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadNotice() async {
    final n = await Notice.fetch(Store.teacherMainRoom);
    if (!mounted) return;
    setState(() {
      loadingNotice = false;
      notice = n?['text'] as String?;
    });
  }

  void _join(String room) {
    final name = nameCtrl.text.trim();
    if (name.isEmpty) {
      toast(context, 'لطفاً نامت را وارد کن تا استاد بشناسدت');
      return;
    }
    Store.name = name;
    push(context, ClassRoomPage(room: room, name: name, teacher: false, title: room == Store.teacherMainRoom ? 'کلاس استاد ${Store.teacherName}' : 'کلاس $room'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('کلاس آنلاین')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 100), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [kBrand, kBrand2]), borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              CircleAvatar(radius: 26, backgroundColor: Colors.white, child: Icon(Icons.school_rounded, color: kBrand, size: 30)),
              SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('کلاس استاد ${Store.teacherName}', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('ویدیو، صدا، تخته هوشمند، نظرسنجی زنده و چت — بدون نیاز به ثبت‌نام', style: TextStyle(color: Colors.white70, fontSize: 12.5)),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white.withAlpha(40), borderRadius: BorderRadius.circular(14)),
              child: Text(
                loadingNotice ? 'در حال دریافت اطلاعیه کلاس...' : (notice == null || notice!.isEmpty ? 'اطلاعیه‌ای ثبت نشده است.' : '\uD83D\uDCE2 $notice'),
                style: const TextStyle(color: Colors.white, height: 1.6),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 6),
        ValueListenableBuilder<int>(
          valueListenable: Store.tick,
          builder: (context, _, __) => MenuTile(
            icon: Icons.mark_email_unread_rounded,
            color: kPink,
            title: 'تکالیف و پیام‌های استاد',
            subtitle: Store.pendingCount > 0 ? '${Store.pendingCount} تکلیف منتظر توست' : 'تکالیف، آزمون‌ها، پیام صوتی و بازخوردها',
            badge: Store.pendingCount > 0 ? '${Store.pendingCount}' : null,
            onTap: () => push(context, const MailboxPage()),
          ),
        ),
        MenuTile(
          icon: Icons.draw_rounded,
          color: kTeal,
          title: 'تخته تمرین شخصی',
          subtitle: 'روی کاغذ خط‌دار انگلیسی خوش‌خطی تمرین کن یا یادداشت بکش',
          onTap: () => push(context, const BoardStudioPage(storeKey: 'wb_student', title: 'تخته تمرین من')),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: 'نام نمایشی تو در کلاس', border: OutlineInputBorder(), prefixIcon: Icon(Icons.person_rounded)),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          onPressed: () => _join(Store.teacherMainRoom),
          icon: const Icon(Icons.video_call_rounded),
          label: const Text('ورود به کلاس استاد', style: TextStyle(fontSize: 16)),
        ),
        const SectionTitle('ورود با کد کلاس'),
        Row(children: [
          Expanded(
            child: TextField(
              controller: codeCtrl,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(hintText: 'مثلاً 482913', border: OutlineInputBorder()),
              onSubmitted: (_) {
                final c = sanitizeRoom(codeCtrl.text);
                if (c.isNotEmpty) _join(c);
              },
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.tonal(
            onPressed: () {
              final c = sanitizeRoom(codeCtrl.text);
              if (c.isEmpty) {
                toast(context, 'کد کلاس را وارد کن');
                return;
              }
              _join(c);
            },
            child: const Text('ورود'),
          ),
        ]),
        const SizedBox(height: 12),
        InfoBox(
            Plat.isDesktop
                ? 'برای بهترین کیفیت: از هدست استفاده کن و با کابل یا Wi-Fi پایدار وصل شو. اگر صدا یا تصویر کار نکرد، در ویندوز به Settings › Privacy & security › Camera / Microphone برو و دسترسی «Desktop apps» را روشن کن.'
                : 'برای بهترین کیفیت: از هدفون استفاده کن، به Wi-Fi وصل شو و هنگام ورود اجازه دسترسی به دوربین و میکروفون را بده. تصویر و صدا مستقیم بین دستگاه‌ها رد و بدل می‌شود (P2P).',
            icon: Icons.headset_mic_rounded),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => push(context, Store.teacherLogged ? const TeacherHome() : const TeacherLogin()),
          icon: const Icon(Icons.admin_panel_settings_rounded),
          label: const Text('ورود استاد'),
        ),
      ]),
    );
  }
}

class TeacherLogin extends StatefulWidget {
  const TeacherLogin({super.key});
  @override
  State<TeacherLogin> createState() => _TeacherLoginState();
}

class _TeacherLoginState extends State<TeacherLogin> {
  final u = TextEditingController();
  final p = TextEditingController();
  bool hide = true;

  @override
  void dispose() {
    u.dispose();
    p.dispose();
    super.dispose();
  }

  void _login() {
    if (u.text.trim().toLowerCase() == Store.teacherUser && p.text == Store.teacherPass) {
      Store.teacherLogged = true;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const TeacherHome()));
    } else {
      toast(context, 'نام کاربری یا رمز عبور اشتباه است');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('ورود استاد')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(20), children: [
              const Icon(Icons.lock_person_rounded, size: 80, color: kBrand),
              const SizedBox(height: 16),
              TextField(
                controller: u,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(labelText: 'نام کاربری', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: p,
                obscureText: hide,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: 'رمز عبور',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(icon: Icon(hide ? Icons.visibility : Icons.visibility_off), onPressed: () => setState(() => hide = !hide)),
                ),
                onSubmitted: (_) => _login(),
              ),
              const SizedBox(height: 18),
              FilledButton(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)), onPressed: _login, child: const Text('ورود')),
            ]),
          ),
        ),
      );
}

// =====================================================================
//  Live class room
// =====================================================================
const _bgDark = Color(0xFF12101C);
const _panel = Color(0xFF1B1830);

class ClassRoomPage extends StatefulWidget {
  final String room, name, title;
  final bool teacher;
  const ClassRoomPage({super.key, required this.room, required this.name, required this.teacher, required this.title});
  @override
  State<ClassRoomPage> createState() => _ClassRoomPageState();
}

class _ClassRoomPageState extends State<ClassRoomPage> {
  late final ClassSession s;
  bool _endShown = false;
  String? pinned; // peer id, or 'me'
  String? myStage; // local override (students)
  String _lastStage = 'video';
  int sideTab = 0; // 0 chat, 1 people, 2 tools
  bool sideOpen = true;
  final chatCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    s = ClassSession(room: widget.room, name: widget.name, teacher: widget.teacher);
    s.addListener(_changed);
    s.start();
  }

  void _changed() {
    if (s.ended && !_endShown && mounted) {
      _endShown = true;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (c) => AlertDialog(
          title: const Text('پایان کلاس'),
          content: Text(s.endedReason ?? ''),
          actions: [
            FilledButton(
                onPressed: () {
                  Navigator.pop(c);
                  Navigator.pop(context);
                },
                child: const Text('باشه')),
          ],
        ),
      );
    }
  }

  @override
  void dispose() {
    chatCtrl.dispose();
    s.removeListener(_changed);
    s.leave().whenComplete(() => s.dispose());
    super.dispose();
  }

  String get stageMode => myStage ?? s.stage;

  void _toggleBoard() {
    final next = stageMode == 'board' ? 'video' : 'board';
    if (s.teacher) {
      s.setStage(next);
    } else {
      setState(() => myStage = next == s.stage ? null : next);
    }
  }

  // ------------------------------------------------------------ tiles
  Widget _tile({
    required String name,
    RTCVideoRenderer? r,
    required bool video,
    required bool mic,
    bool hand = false,
    bool isTeacher = false,
    bool mirror = false,
    bool contain = false,
    bool screen = false,
    String? state,
    VoidCallback? onTap,
    bool isPinned = false,
  }) {
    final t = Container(
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1B2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: hand ? kAccent : (isPinned ? kPink : (isTeacher ? kBrand2 : Colors.transparent)), width: 2.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(fit: StackFit.expand, children: [
        if (video && r != null)
          RTCVideoView(r, mirror: mirror, objectFit: contain ? RTCVideoViewObjectFit.RTCVideoViewObjectFitContain : RTCVideoViewObjectFit.RTCVideoViewObjectFitCover)
        else
          Center(
            child: CircleAvatar(
              radius: 30,
              backgroundColor: isTeacher ? kBrand : Colors.blueGrey,
              child: Text(name.isEmpty ? '?' : name.characters.first, style: const TextStyle(color: Colors.white, fontSize: 24)),
            ),
          ),
        Positioned(
          left: 6,
          right: 6,
          bottom: 6,
          child: Row(children: [
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                child: Text('${isTeacher ? "\uD83D\uDC69\u200D\uD83C\uDFEB " : ""}${screen ? "\uD83D\uDDA5 " : ""}$name',
                    overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12)),
              ),
            ),
            const SizedBox(width: 4),
            if (!mic) const CircleAvatar(radius: 11, backgroundColor: kBad, child: Icon(Icons.mic_off, size: 13, color: Colors.white)),
            if (hand) const Padding(padding: EdgeInsets.only(left: 4), child: Text('✋', style: TextStyle(fontSize: 18))),
          ]),
        ),
        if (state != null && state != 'connected')
          Positioned(
            top: 6,
            right: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
              child: Text(state, style: const TextStyle(color: Colors.white70, fontSize: 10)),
            ),
          ),
        if (isPinned)
          const Positioned(top: 6, left: 6, child: Icon(Icons.push_pin_rounded, color: kPink, size: 18)),
      ]),
    );
    if (onTap == null) return t;
    return MouseRegion(cursor: SystemMouseCursors.click, child: GestureDetector(onTap: onTap, child: t));
  }

  Widget _meTile({bool big = false}) {
    if (s.sharing && big) {
      return _tile(name: '${s.name} (صفحه من)', r: s.screenRenderer, video: true, mic: s.mic, isTeacher: s.teacher, contain: true, screen: true);
    }
    return _tile(
      name: '${s.name} (من)',
      r: s.localRenderer,
      video: s.cam && s.local != null,
      mic: s.mic,
      hand: s.hand,
      isTeacher: s.teacher,
      mirror: true,
      screen: s.sharing,
      isPinned: pinned == 'me',
      onTap: () => setState(() => pinned = pinned == 'me' ? null : 'me'),
    );
  }

  Widget _peerTile(Peer p, {bool big = false}) => _tile(
        name: p.name,
        r: p.renderer,
        video: (p.cam || p.screen) && p.stream != null,
        mic: p.mic,
        hand: p.hand,
        isTeacher: p.isTeacher,
        state: p.state,
        contain: big && p.screen,
        screen: p.screen,
        isPinned: pinned == p.id,
        onTap: () => setState(() => pinned = pinned == p.id ? null : p.id),
      );

  /// Who should be large on the stage (null => gallery).
  String? _featuredId() {
    if (s.sharing) return 'me';
    final pres = s.presenter;
    if (pres != null) return pres.id;
    if (pinned != null && (pinned == 'me' || s.peers.containsKey(pinned))) return pinned;
    if (!s.teacher) {
      for (final p in s.peers.values) {
        if (p.isTeacher) return p.id;
      }
    }
    return null;
  }

  Widget _featured(String id) => id == 'me' ? _meTile(big: true) : _peerTile(s.peers[id]!, big: true);

  List<Widget> _stripTiles(String? exclude) => [
        if (exclude != 'me' || (s.sharing && exclude == 'me')) _meTile(),
        for (final p in s.peers.values)
          if (p.id != exclude) _peerTile(p),
      ];

  Widget _gallery(double width) {
    final tiles = <Widget>[_meTile(), for (final p in s.peers.values) _peerTile(p)];
    final n = tiles.length;
    var cols = width > 1100 ? (n <= 1 ? 1 : (n <= 4 ? 2 : (n <= 9 ? 3 : 4))) : (n <= 1 ? 1 : 2);
    cols = max(1, cols);
    final ratio = width > 700 ? 16 / 10 : (n <= 2 ? 1.3 : 0.9);
    return GridView.count(crossAxisCount: cols, childAspectRatio: ratio, padding: const EdgeInsets.all(4), children: tiles);
  }

  Widget _strip(String? exclude, double h) {
    final tiles = _stripTiles(exclude);
    if (tiles.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: h,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        children: [for (final t in tiles) SizedBox(width: h * 1.45, child: t)],
      ),
    );
  }

  Widget _boardStage() => BoardView(
        board: s.board,
        dark: true,
        extra: s.teacher
            ? [
                Tooltip(
                  message: s.board.allowAll ? 'همه می‌توانند بنویسند (لمس برای قفل)' : 'فقط استاد می‌نویسد (لمس برای آزاد کردن)',
                  child: IconButton(
                    onPressed: () => setState(() => s.board.setPermission(all: !s.board.allowAll)),
                    icon: Icon(s.board.allowAll ? Icons.lock_open_rounded : Icons.lock_rounded, color: s.board.allowAll ? kGood : Colors.white70),
                  ),
                ),
              ]
            : const [],
      );

  Widget _stage(double width, {required bool wide}) {
    final mode = stageMode;
    Widget main;
    Widget? strip;
    final f = _featuredId();
    if (mode == 'board') {
      main = _boardStage();
      strip = _strip(null, wide ? 112 : 92);
    } else if (f != null) {
      main = _featured(f);
      strip = _strip(f, wide ? 132 : 110);
    } else {
      main = _gallery(width);
    }
    return Column(children: [
      if (!s.teacherPresent && s.connected)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: kAccent.withAlpha(50), borderRadius: BorderRadius.circular(12)),
          child: const Text('⏳ استاد هنوز وارد کلاس نشده‌اند. به محض ورود، تصویر ایشان اینجا نمایش داده می‌شود.', style: TextStyle(color: Colors.white)),
        ),
      Expanded(
        child: Stack(children: [
          Positioned.fill(child: main),
          Positioned.fill(child: LiveOverlay(tools: s.tools)),
        ]),
      ),
      if (strip != null) strip,
    ]);
  }

  // ------------------------------------------------------------ panels
  Widget _chatPanel({bool sheet = false}) {
    final locked = s.chatLocked && !s.teacher;
    return Column(children: [
      Expanded(
        child: s.chat.isEmpty
            ? const Center(child: Text('هنوز پیامی نیست', style: TextStyle(color: Colors.white38)))
            : ListView(reverse: true, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), children: [
                for (final m in s.chat.reversed)
                  Align(
                    alignment: m.mine ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      padding: const EdgeInsets.all(10),
                      constraints: const BoxConstraints(maxWidth: 280),
                      decoration: BoxDecoration(
                        color: m.mine ? kBrand.withAlpha(90) : (m.role == 'teacher' ? kAccent.withAlpha(70) : Colors.white.withAlpha(22)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${m.role == 'teacher' ? '\uD83D\uDC69\u200D\uD83C\uDFEB ' : ''}${m.name}  •  ${m.at.hour}:${m.at.minute.toString().padLeft(2, '0')}',
                            style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Colors.white70)),
                        SelectableText(m.text, style: const TextStyle(color: Colors.white)),
                      ]),
                    ),
                  ),
              ]),
      ),
      Padding(
        padding: const EdgeInsets.all(8),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: chatCtrl,
              enabled: !locked,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: locked ? 'گفتگو توسط استاد بسته شده' : 'پیام...',
                hintStyle: const TextStyle(color: Colors.white38),
                fillColor: Colors.white.withAlpha(18),
                isDense: true,
              ),
              onSubmitted: (v) {
                s.sendChat(v);
                chatCtrl.clear();
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send_rounded, color: kBrand2),
            onPressed: locked
                ? null
                : () {
                    s.sendChat(chatCtrl.text);
                    chatCtrl.clear();
                  },
          ),
        ]),
      ),
    ]);
  }

  Widget _peoplePanel() {
    final queue = s.handQueue;
    return ListView(padding: const EdgeInsets.all(10), children: [
      Text('شرکت‌کنندگان (${s.peers.length + 1})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white)),
      const SizedBox(height: 8),
      if (s.teacher)
        Wrap(spacing: 6, runSpacing: 6, children: [
          ActionChip(avatar: const Icon(Icons.mic_off, size: 18), label: const Text('بی‌صدا کردن همه'), onPressed: s.muteAll),
          ActionChip(avatar: const Icon(Icons.videocam_off_rounded, size: 18), label: const Text('خاموشی دوربین‌ها'), onPressed: s.camsOffAll),
          ActionChip(avatar: const Text('✋'), label: const Text('پایین آوردن دست‌ها'), onPressed: s.lowerAll),
          ActionChip(
            avatar: Icon(s.locked ? Icons.lock : Icons.lock_open, size: 18),
            label: Text(s.locked ? 'کلاس قفل است' : 'قفل کردن کلاس'),
            onPressed: s.toggleLock,
          ),
          ActionChip(
            avatar: Icon(s.chatLocked ? Icons.speaker_notes_off_rounded : Icons.chat_rounded, size: 18),
            label: Text(s.chatLocked ? 'گفتگو بسته است' : 'بستن گفتگو'),
            onPressed: s.toggleChatLock,
          ),
        ]),
      if (queue.isNotEmpty) ...[
        const SizedBox(height: 12),
        const Text('✋ صف نوبت', style: TextStyle(color: kAccent, fontWeight: FontWeight.w900)),
        for (var i = 0; i < queue.length; i++)
          Container(
            margin: const EdgeInsets.symmetric(vertical: 3),
            decoration: BoxDecoration(color: kAccent.withAlpha(35), borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              dense: true,
              leading: CircleAvatar(radius: 13, backgroundColor: kAccent, child: Text('${i + 1}', style: const TextStyle(fontSize: 12, color: Colors.white))),
              title: Text(queue[i].name, style: const TextStyle(color: Colors.white)),
              subtitle: Text(ago(queue[i].handAt), style: const TextStyle(color: Colors.white54, fontSize: 11)),
              trailing: s.teacher
                  ? TextButton(onPressed: () => s.lowerHand(queue[i].id), child: const Text('پاسخ داده شد'))
                  : null,
            ),
          ),
      ],
      const SizedBox(height: 8),
      ListTile(
        leading: const Icon(Icons.person, color: Colors.white70),
        title: Text('${s.name} (من)', style: const TextStyle(color: Colors.white)),
        trailing: Icon(s.mic ? Icons.mic : Icons.mic_off, color: Colors.white54),
      ),
      for (final p in s.peers.values)
        ListTile(
          leading: Icon(p.isTeacher ? Icons.school : Icons.person_outline, color: p.isTeacher ? kBrand2 : Colors.white70),
          title: Text('${p.name}${p.hand ? '  ✋' : ''}${p.screen ? '  \uD83D\uDDA5' : ''}', style: const TextStyle(color: Colors.white)),
          subtitle: Text(p.state, style: const TextStyle(color: Colors.white38, fontSize: 11)),
          trailing: s.teacher && !p.isTeacher
              ? Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                    tooltip: s.board.allowed.contains(p.id) ? 'گرفتن قلم تخته' : 'دادن قلم تخته',
                    icon: Icon(Icons.draw_rounded, color: s.board.allowAll || s.board.allowed.contains(p.id) ? kGood : Colors.white38),
                    onPressed: () => setState(() => s.board.togglePersonAllowed(p.id)),
                  ),
                  IconButton(tooltip: 'بی‌صدا', icon: Icon(p.mic ? Icons.mic : Icons.mic_off, color: Colors.white70), onPressed: () => s.mutePeer(p.id)),
                  IconButton(tooltip: 'خارج کردن', icon: const Icon(Icons.person_remove, color: kBad), onPressed: () => s.kick(p.id)),
                ])
              : Icon(p.mic ? Icons.mic : Icons.mic_off, color: Colors.white54),
        ),
    ]);
  }

  Widget _toolCard(IconData ic, String title, String sub, List<Color> colors, VoidCallback onTap) => Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(gradient: LinearGradient(colors: colors, begin: Alignment.topRight, end: Alignment.bottomLeft), borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Icon(ic, color: Colors.white, size: 26),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13.5)),
              Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
            ]),
          ]),
        ),
      );

  Future<void> _loadDraft() async {
    final raw = Store.p.getString('wb_draft');
    if (raw == null) {
      toast(context, 'تخته آماده‌ای پیدا نشد. از پنل استاد › کلاس زنده › «تخته هوشمند و آماده‌سازی درس» صفحات را آماده کنید.');
      return;
    }
    try {
      s.board.loadJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
      s.setStage('board');
      toast(context, 'تخته آماده برای همه بارگذاری شد ✓');
    } catch (_) {
      toast(context, 'بارگذاری ممکن نشد');
    }
  }

  Future<void> _saveAttendance() async {
    try {
      final f = await Plat.saveBytes('Shavix_Attendance_${Plat.stamp()}.csv', utf8.encode(s.attendanceCsv()));
      if (!mounted) return;
      toast(context, 'حضور و غیاب ذخیره شد: ${f.path}');
      await Plat.openFolder(f.parent.path);
    } catch (e) {
      if (mounted) toast(context, 'ذخیره نشد: $e');
    }
  }

  Widget _toolsPanel() {
    final cards = <Widget>[
      _toolCard(Icons.how_to_vote_rounded, 'نظرسنجی / آزمونک', 'درست‌غلط، چهارگزینه‌ای، سنجش فهم', const [Color(0xFF6C4DFF), Color(0xFFB04DFF)], () => showPollComposer(context, s.tools)),
      _toolCard(Icons.timer_rounded, 'تایمر کلاس', 'شمارش معکوس روی صفحه همه', kSunset, () => showTimerComposer(context, s.tools)),
      _toolCard(Icons.casino_rounded, 'انتخاب تصادفی', 'گردونه انتخاب دانش‌آموز', kMint, () {
        if (s.students.isEmpty) {
          toast(context, 'هنوز دانش‌آموزی در کلاس نیست');
          return;
        }
        s.tools.pickRandom(s.students);
      }),
      _toolCard(Icons.style_rounded, 'کارت واژه', 'نمایش و تلفظ خودکار برای همه', kRose, () => showCardComposer(context, s.tools)),
      _toolCard(stageMode == 'board' ? Icons.videocam_rounded : Icons.draw_rounded, stageMode == 'board' ? 'بازگشت به تصویر' : 'تخته برای همه', 'صحنه همه را عوض کن', kOcean, _toggleBoard),
      _toolCard(Icons.upload_file_rounded, 'تخته آماده', 'بارگذاری درسی که قبلاً آماده کرده‌اید', kNight, _loadDraft),
      _toolCard(Icons.fact_check_rounded, 'حضور و غیاب', 'ذخیره فایل CSV با ساعت ورود و خروج', const [Color(0xFF12B5A6), Color(0xFF4F8BFF)], _saveAttendance),
      if (Plat.isDesktop)
        _toolCard(s.sharing ? Icons.stop_screen_share_rounded : Icons.screen_share_rounded, s.sharing ? 'توقف اشتراک' : 'اشتراک صفحه', 'نمایش صفحه یا پنجره ویندوز', const [Color(0xFFFF7A45), Color(0xFFFF5FA2)], _toggleShare),
    ];
    return ListView(padding: const EdgeInsets.all(10), children: [
      const Text('جعبه ابزار استاد', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
      const SizedBox(height: 8),
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.25,
        children: cards,
      ),
      const SizedBox(height: 12),
      const Text('واکنش سریع', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      _reactionRow(),
      const SizedBox(height: 12),
      if (Plat.isDesktop)
        const Text('میان‌برها: Ctrl+M میکروفون • Ctrl+E دوربین • Ctrl+B تخته • Ctrl+Z / Ctrl+Y برگرداندن روی تخته',
            style: TextStyle(color: Colors.white38, fontSize: 11, height: 1.6)),
    ]);
  }

  Widget _reactionRow() => Wrap(spacing: 4, runSpacing: 4, children: [
        for (final e in reactionEmojis)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => s.tools.react(e),
            child: Padding(padding: const EdgeInsets.all(6), child: Text(e, style: const TextStyle(fontSize: 24))),
          ),
      ]);

  void _sheet(Widget Function() builder, {double frac = 0.65}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(c).size.height * frac,
          child: AnimatedBuilder(animation: s, builder: (_, __) => builder()),
        ),
      ),
    ).whenComplete(() => s.markRead());
  }

  void _openReactions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _panel,
      builder: (c) => SafeArea(child: Padding(padding: const EdgeInsets.all(16), child: _reactionRow())),
    );
  }

  // ------------------------------------------------------------ desktop: screen share + devices
  Future<void> _toggleShare() async {
    if (s.sharing) {
      await s.stopShare();
      return;
    }
    final src = await showDialog<DesktopCapturerSource>(context: context, builder: (_) => const _ScreenPicker());
    if (src == null) return;
    final ok = await s.startShare(src);
    if (!mounted) return;
    toast(context, ok ? 'اشتراک صفحه شروع شد' : 'اشتراک صفحه ممکن نشد');
  }

  Future<void> _devices() async {
    await showDialog<void>(context: context, builder: (_) => _DeviceDialog(session: s));
  }

  // ------------------------------------------------------------ controls
  Widget _ctl(IconData ic, String label, VoidCallback f, {Color? bg, int badge = 0, String? tip}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Tooltip(
          message: tip ?? label,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Stack(clipBehavior: Clip.none, children: [
              InkWell(
                onTap: f,
                customBorder: const CircleBorder(),
                child: CircleAvatar(radius: 24, backgroundColor: bg ?? Colors.white24, child: Icon(ic, color: Colors.white)),
              ),
              if (badge > 0)
                Positioned(
                  top: -4,
                  right: -4,
                  child: CircleAvatar(radius: 10, backgroundColor: kBad, child: Text('$badge', style: const TextStyle(fontSize: 11, color: Colors.white))),
                ),
            ]),
            const SizedBox(height: 3),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
          ]),
        ),
      );

  Widget _controls({required bool wide}) {
    final board = stageMode == 'board';
    void side(int t) {
      if (wide) {
        setState(() {
          if (sideOpen && sideTab == t) {
            sideOpen = false;
          } else {
            sideOpen = true;
            sideTab = t;
          }
        });
        if (t == 0) s.markRead();
      } else {
        if (t == 0) {
          s.markRead();
          _sheet(() => _chatPanel(sheet: true));
        } else if (t == 1) {
          _sheet(_peoplePanel);
        } else {
          _sheet(_toolsPanel, frac: 0.8);
        }
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _ctl(s.mic ? Icons.mic : Icons.mic_off, 'میکروفون', s.toggleMic, bg: s.mic ? null : kBad, tip: 'میکروفون (Ctrl+M)'),
          _ctl(s.cam ? Icons.videocam : Icons.videocam_off, 'دوربین', s.toggleCam, bg: s.cam ? null : kBad, tip: 'دوربین (Ctrl+E)'),
          if (Plat.isMobile) _ctl(Icons.cameraswitch_rounded, 'چرخش', s.switchCamera),
          if (Plat.isMobile) _ctl(s.speaker ? Icons.volume_up : Icons.hearing, s.speaker ? 'بلندگو' : 'گوشی', s.toggleSpeaker),
          if (Plat.isDesktop) _ctl(Icons.settings_input_component_rounded, 'دستگاه‌ها', _devices, tip: 'انتخاب دوربین، میکروفون و بلندگو'),
          if (Plat.isDesktop && s.teacher) _ctl(s.sharing ? Icons.stop_screen_share_rounded : Icons.screen_share_rounded, s.sharing ? 'توقف اشتراک' : 'اشتراک صفحه', _toggleShare, bg: s.sharing ? kOrange : null),
          _ctl(board ? Icons.videocam_rounded : Icons.draw_rounded, board ? 'تصویر' : 'تخته', _toggleBoard, bg: board ? kTeal : null, tip: 'تخته هوشمند (Ctrl+B)'),
          if (!s.teacher) _ctl(Icons.back_hand_rounded, 'دست', s.toggleHand, bg: s.hand ? kAccent : null, tip: 'بالا بردن دست (Ctrl+H)'),
          _ctl(Icons.emoji_emotions_rounded, 'واکنش', _openReactions),
          _ctl(Icons.chat_rounded, 'گفتگو', () => side(0), badge: s.unread),
          _ctl(Icons.groups_rounded, 'افراد', () => side(1), badge: s.teacher ? s.handQueue.length : 0),
          if (s.teacher) _ctl(Icons.auto_awesome_rounded, 'ابزارها', () => side(2), bg: kBrand),
          if (s.teacher) _ctl(Icons.stop_circle_rounded, 'پایان برای همه', s.endForAll, bg: kBad),
          _ctl(Icons.call_end_rounded, 'خروج', () => Navigator.pop(context), bg: kBad),
        ]),
      ),
    );
  }

  Widget _sidebar() {
    final tabs = <List<dynamic>>[
      [Icons.chat_rounded, 'گفتگو'],
      [Icons.groups_rounded, 'افراد'],
      if (s.teacher) [Icons.auto_awesome_rounded, 'ابزارها'],
    ];
    final tab = sideTab.clamp(0, tabs.length - 1);
    if (tab == 0 && s.unread > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) s.markRead();
      });
    }
    return Container(
      width: 350,
      margin: const EdgeInsets.fromLTRB(8, 8, 0, 8),
      decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(20)),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(children: [
            for (var i = 0; i < tabs.length; i++)
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => sideTab = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(gradient: tab == i ? const LinearGradient(colors: kAurora) : null, borderRadius: BorderRadius.circular(14)),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(tabs[i][0] as IconData, size: 18, color: Colors.white),
                      const SizedBox(width: 6),
                      Text(tabs[i][1] as String, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
                    ]),
                  ),
                ),
              ),
            IconButton(onPressed: () => setState(() => sideOpen = false), icon: const Icon(Icons.close_rounded, color: Colors.white54)),
          ]),
        ),
        Expanded(child: tab == 0 ? _chatPanel() : (tab == 1 ? _peoplePanel() : _toolsPanel())),
      ]),
    );
  }

  Widget _topBar() {
    final peers = s.peers.length + 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(children: [
        IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white)),
        const SizedBox(width: 4),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.title, style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.w800)),
            Text('$peers نفر • ${s.status}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white60)),
          ]),
        ),
        _ClassClock(since: s.startedAt),
        if (s.room != Store.teacherMainRoom)
          IconButton(
            tooltip: 'کپی کد کلاس',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: s.room));
              toast(context, 'کد کلاس کپی شد: ${s.room}');
            },
            icon: const Icon(Icons.tag_rounded, color: Colors.white70),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: s,
      builder: (context, _) {
        if (s.stage != _lastStage) {
          _lastStage = s.stage;
          myStage = null;
        }
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyM, control: true): s.toggleMic,
            const SingleActivator(LogicalKeyboardKey.keyE, control: true): s.toggleCam,
            const SingleActivator(LogicalKeyboardKey.keyB, control: true): _toggleBoard,
            const SingleActivator(LogicalKeyboardKey.keyH, control: true): () {
              if (!s.teacher) s.toggleHand();
            },
            const SingleActivator(LogicalKeyboardKey.keyZ, control: true): s.board.undo,
            const SingleActivator(LogicalKeyboardKey.keyY, control: true): s.board.redo,
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              backgroundColor: _bgDark,
              body: SafeArea(
                child: LayoutBuilder(builder: (context, cons) {
                  final wide = cons.maxWidth >= 1000;
                  final mainCol = Column(children: [
                    _topBar(),
                    Expanded(child: _stage(wide && sideOpen ? cons.maxWidth - 360 : cons.maxWidth, wide: wide)),
                    _controls(wide: wide),
                  ]);
                  if (!wide) return mainCol;
                  return Row(children: [
                    Expanded(child: mainCol),
                    if (sideOpen) _sidebar(),
                  ]);
                }),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ClassClock extends StatefulWidget {
  final int since;
  const _ClassClock({required this.since});
  @override
  State<_ClassClock> createState() => _ClassClockState();
}

class _ClassClockState extends State<_ClassClock> {
  Timer? t;
  @override
  void initState() {
    super.initState();
    t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = DateTime.now().millisecondsSinceEpoch - widget.since;
    final secs = d ~/ 1000;
    final h = secs ~/ 3600, m = (secs % 3600) ~/ 60, sec = secs % 60;
    final txt = '${h > 0 ? '$h:' : ''}${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: kBad.withAlpha(50), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.fiber_manual_record_rounded, color: kBad, size: 12),
        const SizedBox(width: 4),
        Text(txt, textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
      ]),
    );
  }
}

/// Windows/macOS screen & window picker.
class _ScreenPicker extends StatefulWidget {
  const _ScreenPicker();
  @override
  State<_ScreenPicker> createState() => _ScreenPickerState();
}

class _ScreenPickerState extends State<_ScreenPicker> {
  List<DesktopCapturerSource> sources = [];
  bool loading = true;
  SourceType type = SourceType.Screen;
  DesktopCapturerSource? selected;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final l = await desktopCapturer.getSources(types: [type], thumbnailSize: ThumbnailSize(320, 180));
      if (!mounted) return;
      setState(() {
        sources = l;
        loading = false;
        error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('چه چیزی نمایش داده شود؟'),
      content: SizedBox(
        width: 640,
        height: 420,
        child: Column(children: [
          SegmentedButton<SourceType>(
            segments: const [
              ButtonSegment(value: SourceType.Screen, icon: Icon(Icons.desktop_windows_rounded), label: Text('کل صفحه')),
              ButtonSegment(value: SourceType.Window, icon: Icon(Icons.web_asset_rounded), label: Text('یک پنجره')),
            ],
            selected: {type},
            onSelectionChanged: (v) {
              type = v.first;
              selected = null;
              _load();
            },
          ),
          const SizedBox(height: 12),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : (error != null
                    ? Center(child: Text('فهرست صفحه‌ها در دسترس نیست:\n$error', textAlign: TextAlign.center))
                    : GridView.count(
                        crossAxisCount: type == SourceType.Screen ? 2 : 3,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.3,
                        children: [
                          for (final src in sources)
                            InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => setState(() => selected = src),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: selected?.id == src.id ? kBrand : Colors.grey.withAlpha(80), width: selected?.id == src.id ? 3 : 1),
                                ),
                                child: Column(children: [
                                  Expanded(
                                    child: src.thumbnail != null
                                        ? Image.memory(src.thumbnail!, gaplessPlayback: true, fit: BoxFit.contain)
                                        : Icon(type == SourceType.Screen ? Icons.monitor_rounded : Icons.web_asset_rounded, size: 48, color: kBrand),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(src.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                                ]),
                              ),
                            ),
                        ],
                      )),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('انصراف')),
        FilledButton.icon(
          onPressed: selected == null ? null : () => Navigator.pop(context, selected),
          icon: const Icon(Icons.screen_share_rounded),
          label: const Text('شروع اشتراک'),
        ),
      ],
    );
  }
}

/// Camera / microphone / speaker selection (desktop).
class _DeviceDialog extends StatefulWidget {
  final ClassSession session;
  const _DeviceDialog({required this.session});
  @override
  State<_DeviceDialog> createState() => _DeviceDialogState();
}

class _DeviceDialogState extends State<_DeviceDialog> {
  List<MediaDeviceInfo> cams = [], mics = [], outs = [];
  bool loading = true;
  String? cam, mic, out;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = widget.session;
    final c = await s.devices('videoinput');
    final m = await s.devices('audioinput');
    final o = await s.devices('audiooutput');
    if (!mounted) return;
    setState(() {
      cams = c;
      mics = m;
      outs = o;
      loading = false;
    });
  }

  Widget _section(String title, IconData ic, List<MediaDeviceInfo> list, String? sel, Future<void> Function(String id) onPick) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 4),
        child: Row(children: [Icon(ic, size: 18, color: kBrand), const SizedBox(width: 6), Text(title, style: const TextStyle(fontWeight: FontWeight.w800))]),
      ),
      if (list.isEmpty) Text('دستگاهی پیدا نشد', style: TextStyle(color: softText(context), fontSize: 12)),
      for (final d in list)
        RadioListTile<String>(
          dense: true,
          value: d.deviceId,
          groupValue: sel,
          title: Text(d.label.isEmpty ? d.deviceId : d.label, maxLines: 1, overflow: TextOverflow.ellipsis),
          onChanged: (v) async {
            if (v == null) return;
            await onPick(v);
          },
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    return AlertDialog(
      title: const Text('دستگاه‌های صوتی و تصویری'),
      content: SizedBox(
        width: 480,
        child: loading
            ? const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()))
            : SingleChildScrollView(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _section('دوربین', Icons.videocam_rounded, cams, cam, (id) async {
                    final ok = await s.selectCamera(id);
                    if (!mounted) return;
                    setState(() => cam = id);
                    if (!ok) toast(context, 'این دوربین در دسترس نیست');
                  }),
                  _section('میکروفون', Icons.mic_rounded, mics, mic, (id) async {
                    await s.selectMic(id);
                    if (mounted) setState(() => mic = id);
                  }),
                  _section('بلندگو / هدفون', Icons.headphones_rounded, outs, out, (id) async {
                    await s.selectSpeaker(id);
                    if (mounted) setState(() => out = id);
                  }),
                ]),
              ),
      ),
      actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('بستن'))],
    );
  }
}
