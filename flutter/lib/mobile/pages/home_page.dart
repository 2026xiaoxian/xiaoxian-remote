import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common/formatter/id_formatter.dart';
import 'package:flutter_hbb/mobile/pages/settings_page.dart';
import 'package:flutter_hbb/web/settings_page.dart';
import 'package:get/get.dart';
import '../../common.dart';
import '../../common/widgets/xiaoxian_ui.dart';
import '../../consts.dart';
import '../../models/peer_model.dart';
import '../../models/platform_model.dart';
import '../../models/state_model.dart';
import 'connection_page.dart';

abstract class PageShape extends Widget {
  final String title = "";
  final Widget icon = Icon(null);
  final List<Widget> appBarActions = [];
}

class HomePage extends StatefulWidget {
  static final homeKey = GlobalKey<HomePageState>();

  HomePage() : super(key: homeKey);

  @override
  HomePageState createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  var _selectedIndex = 0;
  int get selectedIndex => _selectedIndex;
  final List<PageShape> _pages = [];
  int _chatPageTabIndex = -1;
  bool get isChatPageCurrentTab => isAndroid
      ? _selectedIndex == _chatPageTabIndex
      : false; // change this when ios have chat page

  void refreshPages() {
    setState(() {
      initPages();
    });
  }

  @override
  void initState() {
    super.initState();
    initPages();
  }

  void initPages() {
    _pages.clear();
    if (!bind.isIncomingOnly()) {
      _pages.add(HomeConnectPage());
    }
    _pages.add(SettingsPage());
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
        onWillPop: () async {
          if (_selectedIndex != 0) {
            setState(() {
              _selectedIndex = 0;
            });
          } else {
            return true;
          }
          return false;
        },
        child: Scaffold(
          // backgroundColor: MyTheme.grayBg,
          appBar: AppBar(
            backgroundColor: Theme.of(context).colorScheme.surface,
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            elevation: 0,
            centerTitle: false,
            titleSpacing: XSpacing.lg,
            systemOverlayStyle: SystemUiOverlayStyle(
              statusBarColor: Theme.of(context).colorScheme.surface,
              statusBarIconBrightness:
                  Theme.of(context).brightness == Brightness.dark
                      ? Brightness.light
                      : Brightness.dark,
              statusBarBrightness:
                  Theme.of(context).brightness == Brightness.dark
                      ? Brightness.dark
                      : Brightness.light,
            ),
            title: appTitle(),
            actions: _pages.elementAt(_selectedIndex).appBarActions,
          ),
          bottomNavigationBar: _pages.length > 1
              ? BottomNavigationBar(
                  key: navigationBarKey,
                  items: _pages
                      .map((page) => BottomNavigationBarItem(
                          icon: page.icon, label: page.title))
                      .toList(),
                  currentIndex: _selectedIndex,
                  type: BottomNavigationBarType.fixed,
                  selectedItemColor: MyTheme.accent, //
                  unselectedItemColor: MyTheme.darkGray,
                  onTap: (index) => setState(() {
                    // close chat overlay when go chat page
                    if (_selectedIndex != index) {
                      _selectedIndex = index;
                      if (isChatPageCurrentTab) {
                        gFFI.chatModel.hideChatIconOverlay();
                        gFFI.chatModel.hideChatWindowOverlay();
                        gFFI.chatModel.mobileClearClientUnread(
                            gFFI.chatModel.currentKey.connId);
                      }
                    }
                  }),
                )
              : null,
          body: _pages.elementAt(_selectedIndex),
        ));
  }

  Widget appTitle() {
    final currentUser = gFFI.chatModel.currentUser;
    final currentKey = gFFI.chatModel.currentKey;
    if (isChatPageCurrentTab &&
        currentUser != null &&
        currentKey.peerId.isNotEmpty) {
      final connected =
          gFFI.serverModel.clients.any((e) => e.id == currentKey.connId);
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Tooltip(
            message: currentKey.isOut
                ? translate('Outgoing connection')
                : translate('Incoming connection'),
            child: Icon(
              currentKey.isOut
                  ? Icons.call_made_rounded
                  : Icons.call_received_rounded,
            ),
          ),
          Expanded(
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "${currentUser.firstName}   ${currentUser.id}",
                  ),
                  if (connected)
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color.fromARGB(255, 133, 246, 199)),
                    ).marginSymmetric(horizontal: 2),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return Text(kAppDisplayName);
  }
}

class HomeConnectPage extends StatefulWidget implements PageShape {
  @override
  final title = translate("Connection");

  @override
  final Widget icon = const Icon(Icons.link_rounded);

  @override
  final appBarActions = <Widget>[];

  @override
  State<HomeConnectPage> createState() => _HomeConnectPageState();
}

class _HomeConnectPageState extends State<HomeConnectPage> {
  final _idController = TextEditingController();
  final _passwordController = TextEditingController();
  final _idFocusNode = FocusNode();
  bool _obscurePassword = true;
  String? _error;
  bool _hasSavedPassword = false;
  Timer? _savedPasswordCheck;

  @override
  void initState() {
    super.initState();
    bind.mainLoadRecentPeers();
    _idController.addListener(_onIdChanged);
    _passwordController.addListener(_clearError);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lastRemoteId = await bind.mainGetLastRemoteId();
      if (mounted && lastRemoteId.isNotEmpty && _idController.text.isEmpty) {
        _idController.text = formatID(lastRemoteId);
        _scheduleSavedPasswordCheck();
      }
    });
  }

  @override
  void dispose() {
    _savedPasswordCheck?.cancel();
    _idController.dispose();
    _passwordController.dispose();
    _idFocusNode.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  void _onIdChanged() {
    _clearError();
    _scheduleSavedPasswordCheck();
  }

  void _scheduleSavedPasswordCheck() {
    _savedPasswordCheck?.cancel();
    _savedPasswordCheck = Timer(
        const Duration(milliseconds: 400), _refreshSavedPassword);
  }

  Future<void> _refreshSavedPassword() async {
    final id = _idController.text.replaceAll(' ', '');
    bool saved = false;
    if (id.isNotEmpty) {
      try {
        saved = await bind.mainPeerHasPassword(id: id);
      } catch (_) {}
    }
    if (!mounted || id != _idController.text.replaceAll(' ', '')) return;
    if (saved != _hasSavedPassword) setState(() => _hasSavedPassword = saved);
  }

  Future<void> _forgetSavedPassword() async {
    final id = _idController.text.replaceAll(' ', '');
    if (id.isEmpty) return;
    await bind.mainForgetPassword(id: id);
    if (mounted) setState(() => _hasSavedPassword = false);
  }

  Future<void> _onConnect() async {
    final id = _idController.text.replaceAll(' ', '');
    if (id.isEmpty) {
      setState(() => _error = translate('Enter Remote ID'));
      return;
    }
    final password = _passwordController.text;
    if (password.isEmpty && !_hasSavedPassword) {
      final saved = await bind.mainPeerHasPassword(id: id);
      if (!mounted) return;
      if (!saved) {
        setState(() => _error = translate('Please enter your password'));
        return;
      }
      setState(() => _hasSavedPassword = true);
    }
    setState(() => _error = null);
    FocusScope.of(context).unfocus();
    connect(context, id, password: password);
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: kMobilePageConstraints,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            XSpacing.lg,
            XSpacing.md,
            XSpacing.lg,
            XSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildConnectCard(context),
              XSectionHeader(
                translate('Recent sessions'),
                padding: const EdgeInsets.only(
                  top: XSpacing.lg,
                  bottom: XSpacing.sm,
                ),
              ),
              _buildRecentPeers(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConnectCard(BuildContext context) {
    final theme = Theme.of(context);
    return XCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          XTextField(
            controller: _idController,
            focusNode: _idFocusNode,
            labelText: translate('Remote ID'),
            hintText: translate('Enter Remote ID'),
            inputFormatters: [IDTextInputFormatter()],
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: XSpacing.md),
          XTextField(
            controller: _passwordController,
            labelText: translate('Password'),
            hintText: translate('Please enter your password'),
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _onConnect(),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
          if (_hasSavedPassword) ...[
            const SizedBox(height: XSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '已保存密码，可直接连接',
                    style: XText.caption.copyWith(
                        color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
                TextButton(
                  onPressed: _forgetSavedPassword,
                  child: const Text('清除密码'),
                ),
              ],
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: XSpacing.sm),
            Text(
              _error!,
              style: XText.caption.copyWith(color: theme.colorScheme.error),
            ),
          ],
          const SizedBox(height: XSpacing.lg),
          XPrimaryButton(
            label: translate('Connect'),
            icon: Icons.arrow_forward_rounded,
            onPressed: _onConnect,
          ),
        ],
      ),
    );
  }

  Widget _buildRecentPeers(BuildContext context) {
    return ListenableBuilder(
      listenable: gFFI.recentPeersModel,
      builder: (context, _) {
        final peers = gFFI.recentPeersModel.peers;
        if (peers.isEmpty) {
          return XEmptyState(
            icon: Icons.devices_other_rounded,
            message: translate('empty_recent_tip'),
            actionLabel: translate('Enter Remote ID'),
            onAction: () => _idFocusNode.requestFocus(),
          );
        }
        final dividerColor = Theme.of(context).brightness == Brightness.dark
            ? XColors.dividerDark
            : XColors.divider;
        return XCard(
          padding: const EdgeInsets.symmetric(vertical: XSpacing.xs),
          child: Column(
            children: [
              for (var i = 0; i < peers.length; i++) ...[
                XDeviceTile(
                  icon: _platformIcon(peers[i].platform),
                  title: peers[i].getId(),
                  subtitle: _peerSubtitle(peers[i]),
                  trailing: _onlineDot(context, peers[i].online),
                  onTap: () => connect(context, peers[i].id),
                ),
                if (i != peers.length - 1)
                  Divider(height: 1, indent: XSpacing.lg, color: dividerColor),
              ],
            ],
          ),
        );
      },
    );
  }

  IconData _platformIcon(String platform) {
    switch (platform) {
      case kPeerPlatformMacOS:
        return Icons.laptop_mac_rounded;
      case kPeerPlatformWindows:
        return Icons.desktop_windows_rounded;
      case kPeerPlatformLinux:
        return Icons.computer_rounded;
      case kPeerPlatformAndroid:
        return Icons.phone_android_rounded;
      default:
        return Icons.devices_other_rounded;
    }
  }

  String _peerSubtitle(Peer peer) {
    final parts = <String>[
      if (peer.alias.isNotEmpty) peer.id,
      if (peer.username.isNotEmpty) peer.username,
      if (peer.hostname.isNotEmpty) peer.hostname,
    ];
    return parts.join(' · ');
  }

  Widget _onlineDot(BuildContext context, bool online) {
    final color = online
        ? const Color(0xFF22C55E)
        : Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.4);
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class WebHomePage extends StatelessWidget {
  final connectionPage =
      ConnectionPage(appBarActions: <Widget>[const WebSettingsPage()]);

  @override
  Widget build(BuildContext context) {
    stateGlobal.isInMainPage = true;
    handleUnilink(context);
    return Scaffold(
      // backgroundColor: MyTheme.grayBg,
      appBar: AppBar(
        centerTitle: true,
        title: Text("$kAppDisplayName (Preview)"),
        actions: connectionPage.appBarActions,
      ),
      body: connectionPage,
    );
  }

  handleUnilink(BuildContext context) {
    if (webInitialLink.isEmpty) {
      return;
    }
    final link = webInitialLink;
    webInitialLink = '';
    final splitter = ["/#/", "/#", "#/", "#"];
    var fakelink = '';
    for (var s in splitter) {
      if (link.contains(s)) {
        var list = link.split(s);
        if (list.length < 2 || list[1].isEmpty) {
          return;
        }
        list.removeAt(0);
        fakelink = "rustdesk://${list.join(s)}";
        break;
      }
    }
    if (fakelink.isEmpty) {
      return;
    }
    final uri = Uri.tryParse(fakelink);
    if (uri == null) {
      return;
    }
    final args = urlLinkToCmdArgs(uri);
    if (args == null || args.isEmpty) {
      return;
    }
    bool isFileTransfer = false;
    bool isViewCamera = false;
    bool isTerminal = false;
    String? id;
    String? password;
    var loginMethod = '';
    for (int i = 0; i < args.length; i++) {
      switch (args[i]) {
        case '--connect':
        case '--play':
          id = args[i + 1];
          i++;
          break;
        case '--file-transfer':
          isFileTransfer = true;
          id = args[i + 1];
          i++;
          break;
        case '--view-camera':
          isViewCamera = true;
          id = args[i + 1];
          i++;
          break;
        case '--terminal':
          isTerminal = true;
          id = args[i + 1];
          i++;
          break;
        case '--terminal-admin':
          setEnvTerminalAdmin();
          isTerminal = true;
          id = args[i + 1];
          i++;
          break;
        case '--password':
          password = args[i + 1];
          i++;
          break;
        case '--request-approval':
          loginMethod = 'request-approval';
          break;
        default:
          break;
      }
    }
    if (id != null) {
      connect(context, id,
          isFileTransfer: isFileTransfer,
          isViewCamera: isViewCamera,
          isTerminal: isTerminal,
          loginMethod: loginMethod,
          password: password);
    }
  }
}
