import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../providers/config_provider.dart';
import '../providers/balance_provider.dart';
import '../providers/usage_provider.dart';
import '../services/auth_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _tokenController = TextEditingController();
  final _authService = AuthService();
  bool _isLoggingIn = false;
  String? _loginStatus;
  bool _tokenCapturedInWebView = false;
  bool _balanceCapturedInWebView = false;
  String? _capturedToken;
  final _loginViewKey = GlobalKey<_LoginWebViewState>();

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        title: const Text('设置'),
        backgroundColor: const Color(0xFF161B22),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Consumer<ConfigProvider>(
        builder: (context, config, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildTokenSection(config),
              const SizedBox(height: 24),
              _buildRefreshSection(config),
              const SizedBox(height: 24),
              _buildInfoSection(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTokenSection(ConfigProvider config) {
    return _sectionCard(
      title: '平台登录',
      icon: Icons.login,
      children: [
        if (config.isConfigured) ...[
          _infoRow('状态', '已登录'),
          const SizedBox(height: 8),
          Text('登录后可获取余额和用量数据，Token 过期后需重新登录',
              style: TextStyle(color: Colors.grey[600], fontSize: 12)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _button('重新登录', () => _startWebLogin(config)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _button('退出登录', () {
                  config.clearToken();
                  setState(() => _loginStatus = null);
                }, color: Colors.red[700]),
              ),
            ],
          ),
        ] else ...[
          const Text(
              '登录 DeepSeek 平台以获取余额和用量数据',
              style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 12),
          _button('网页登录获取 Token',
              _isLoggingIn ? null : () => _startWebLogin(config)),
          if (_loginStatus != null) ...[
            const SizedBox(height: 8),
            Text(_loginStatus!,
                style: TextStyle(
                    color: _loginStatus!.contains('成功')
                        ? Colors.green[400]
                        : _loginStatus!.contains('失败')
                            ? Colors.red[300]
                            : Colors.grey[400],
                    fontSize: 12)),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _tokenController,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: '或手动粘贴 Token',
              hintStyle: TextStyle(color: Colors.grey[600]),
              fillColor: const Color(0xFF0D1117),
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    const BorderSide(color: Color(0xFF30363D)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide:
                    const BorderSide(color: Color(0xFF30363D)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                    color: Color(0xFF3A82F7), width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _button('保存 Token', () {
            final token = _tokenController.text.trim();
            if (token.isEmpty) return;
            config.saveToken(token).then((_) {
              if (config.token != null) {
                _fetchAllData(config.token!);
              }
            });
          }),
        ],
      ],
    );
  }

  void _fetchAllData(String token) {
    context.read<UsageProvider>().fetchUsage(token);
  }

  void _startWebLogin(ConfigProvider config) {
    setState(() {
      _isLoggingIn = true;
      _loginStatus = '正在打开登录页面...';
      _tokenCapturedInWebView = false;
      _balanceCapturedInWebView = false;
      _capturedToken = null;
    });

    late final WebViewController controller;
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            _installHooks(controller);
          },
          onPageFinished: (url) {
            _onPageLoaded(controller, url);
          },
        ),
      )
      ..addJavaScriptChannel(
        'TokenBridge',
        onMessageReceived: (message) {
          final token = message.message.trim();
          if (token.isNotEmpty &&
              token.length > 20 &&
              token != 'undefined' &&
              token != 'null') {
            _handleCapturedToken(token, config, controller, () {
              _loginViewKey.currentState?.markCaptured();
            });
          }
        },
      )
      ..addJavaScriptChannel(
        'DebugBridge',
        onMessageReceived: (message) {
          _loginStatus = message.message.trim();
          if (mounted) setState(() {});
        },
      )
      ..addJavaScriptChannel(
        'BalanceBridge',
        onMessageReceived: (message) {
          final data = message.message.trim();
          if (data.isNotEmpty && data != 'null') {
            _handleBalanceData(data);
          }
        },
      )
      ..loadRequest(Uri.parse('https://platform.deepseek.com/auth'));

    Navigator.of(context)
        .push(
      MaterialPageRoute(
        builder: (_) => _LoginWebView(
          key: _loginViewKey,
          controller: controller,
        ),
      ),
    )
        .then((_) {
      setState(() => _isLoggingIn = false);
    });
  }

  void _installHooks(WebViewController controller) {
    controller.runJavaScript('''
(function() {
  if (window.__ds_hook_v2__) return;
  window.__ds_hook_v2__ = true;
  var tokenDone = false;

  function deliverToken(t) {
    if (tokenDone || !t || typeof t !== 'string') return;
    t = t.trim();
    if (t.length < 20 || t === 'undefined' || t === 'null') return;
    tokenDone = true;
    TokenBridge.postMessage(t);
  }

  function fromAuth(value) {
    if (!value) return;
    var m = /Bearer\\s+(\\S+)/i.exec(String(value));
    if (m && m[1]) deliverToken(m[1]);
    m = /sk-[a-zA-Z0-9]{20,}/.exec(String(value));
    if (m) deliverToken(m[0]);
  }

  function extractBalance(obj) {
    if (!obj || typeof obj !== 'object') return null;
    if (obj.total_balance !== undefined) {
      return {total_balance:obj.total_balance,currency:obj.currency||'CNY',granted_balance:obj.granted_balance,topped_up_balance:obj.topped_up_balance};
    }
    for (var k in obj) {
      if (obj[k] && typeof obj[k] === 'object' && !Array.isArray(obj[k])) {
        var r = extractBalance(obj[k]);
        if (r) return r;
      }
    }
    return null;
  }

  var origFetch = window.fetch;
  if (typeof origFetch === 'function') {
    window.fetch = function(input, init) {
      try { var h = (init&&init.headers)||(input&&input.headers);
        if (h) {
          if (typeof Headers!=='undefined'&&h instanceof Headers) fromAuth(h.get('authorization'));
          else if (Array.isArray(h)) { for(var i=0;i<h.length;i++) if(h[i]&&String(h[i][0]).toLowerCase()==='authorization') fromAuth(h[i][1]); }
          else if (typeof h==='object') { for(var k in h) if(k.toLowerCase()==='authorization') fromAuth(h[k]); }
        }
      } catch(e){}
      return origFetch.apply(this,arguments).then(function(resp){
        if (!window.__balance_done__ && resp.ok) {
          try {
            var c=resp.clone();
            c.text().then(function(t){
              try { var d=JSON.parse(t); var b=extractBalance(d); if(b&&b.total_balance){window.__balance_done__=true;BalanceBridge.postMessage(JSON.stringify(b));} } catch(e2){}
            });
          } catch(e1){}
        }
        return resp;
      });
    };
  }

  var origXHRO = XMLHttpRequest.prototype.open;
  XMLHttpRequest.prototype.open = function() {
    this._ds_url = arguments[1];
    return origXHRO.apply(this, arguments);
  };
  var origSet = XMLHttpRequest.prototype.setRequestHeader;
  XMLHttpRequest.prototype.setRequestHeader = function(name, value) {
    try { if (name && String(name).toLowerCase()==='authorization') fromAuth(value); } catch(e){}
    return origSet.apply(this, arguments);
  };
})();
    ''');
  }

  void _onPageLoaded(WebViewController controller, String url) {
    controller.runJavaScript('''
(function() {
  if (!window.__balance_done__) {
    try {
      var stg = window.localStorage;
      var keys = ['userToken','token','auth_token','access_token','ds_token'];
      for (var i=0;i<keys.length;i++) {
        var v = stg.getItem(keys[i]);
        if (v && v.length > 20 && v !== 'undefined' && v !== 'null') {
          TokenBridge.postMessage(v.trim());
          break;
        }
      }
    } catch(e){}
  }

  if (window.__balance_done__) return;

  var txt = document.body ? (document.body.innerText||'') : '';
  var bal = null, cur = 'CNY';

  var m1 = txt.match(/\\u4f59\\u989d[\\s\\S]*?\\u00a5\\s*([0-9,.]+)/);
  if (m1) bal = m1[1].replace(/,/g,'');
  if (!bal) {
    var m2 = txt.match(/\\u00a5\\s*([0-9,.]+)/g);
    if (m2 && m2.length) {
      var nums = m2.map(function(s){return parseFloat(s.replace(/[^0-9.]/g,''));}).filter(function(n){return !isNaN(n)&&n>0;}).sort(function(a,b){return b-a;});
      if (nums.length>0) bal = String(nums[0]);
    }
  }
  if (bal) { window.__balance_done__ = true; BalanceBridge.postMessage(JSON.stringify({total_balance:bal,currency:cur})); }
})();
    ''');
  }

  void _handleCapturedToken(String token, ConfigProvider config,
      WebViewController controller, VoidCallback onTokenSaved) {
    if (_tokenCapturedInWebView) return;
    _capturedToken = token;
    final now = DateTime.now();
    _authService.verifyUsageToken(token, now.month, now.year).then((valid) {
      if (!mounted) return;
      if (valid) {
        config.saveToken(token).then((_) {
          if (!mounted) return;
          if (config.token != null) {
            _fetchAllData(config.token!);
          }
          _tokenCapturedInWebView = true;
          onTokenSaved();
          setState(() {
            _isLoggingIn = false;
            _loginStatus = '正在获取余额...';
          });
          controller.loadRequest(
              Uri.parse('https://platform.deepseek.com/usage'));
        });
      } else {
        setState(() {
          _loginStatus = 'Token 验证失败，请确保登录后再获取';
        });
      }
    });
  }

  void _handleBalanceData(String jsonStr) {
    if (_balanceCapturedInWebView) return;
    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      final totalBalance = map['total_balance']?.toString();
      if (totalBalance != null && totalBalance.isNotEmpty) {
        _balanceCapturedInWebView = true;
        final balanceResult = {
          'is_available': true,
          'balance_infos': [
            {
              'currency': map['currency'] ?? 'CNY',
              'total_balance': totalBalance,
              'granted_balance': map['granted_balance']?.toString() ?? '0.00',
              'topped_up_balance': map['topped_up_balance']?.toString() ?? '0.00',
            }
          ],
        };
        final json = jsonEncode(balanceResult);
        context.read<ConfigProvider>().saveBalanceJson(json);
        context.read<BalanceProvider>().setBalanceFromWebView(balanceResult);
        setState(() {
          _loginStatus = '余额和 Token 获取成功';
        });
        _loginViewKey.currentState?.markBalanceCaptured();
      }
    } catch (_) {}
  }

  Widget _buildRefreshSection(ConfigProvider config) {
    return _sectionCard(
      title: '自动刷新',
      icon: Icons.update,
      children: [
        SwitchListTile(
          title: const Text('启用自动刷新',
              style: TextStyle(color: Colors.white, fontSize: 14)),
          value: config.autoRefreshEnabled,
          onChanged: config.setAutoRefresh,
          activeColor: const Color(0xFF3A82F7),
          contentPadding: EdgeInsets.zero,
        ),
        if (config.autoRefreshEnabled) ...[
          const SizedBox(height: 8),
          _dropdownRow(
            '刷新间隔',
            ['60', '300', '1800', '3600'],
            ['1 分钟', '5 分钟', '30 分钟', '1 小时'],
            config,
          ),
        ],
      ],
    );
  }

  Widget _dropdownRow(String label, List<String> values,
      List<String> labels, ConfigProvider config) {
    final current = config.refreshIntervalSeconds.toString();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 14)),
        DropdownButton<String>(
          value: values.contains(current) ? current : '60',
          dropdownColor: const Color(0xFF161B22),
          style: const TextStyle(color: Colors.white, fontSize: 13),
          underline: const SizedBox.shrink(),
          items: List.generate(values.length, (i) {
            return DropdownMenuItem(
              value: values[i],
              child: Text(labels[i]),
            );
          }),
          onChanged: (v) {
            if (v != null) {
              config.setRefreshInterval(int.parse(v));
            }
          },
        ),
      ],
    );
  }

  Widget _buildInfoSection() {
    return _sectionCard(
      title: '关于',
      icon: Icons.info_outline,
      children: [
        _infoRow('版本', '1.0.0'),
        const SizedBox(height: 4),
        _infoRow('声明', '非 DeepSeek 官方产品'),
        const SizedBox(height: 4),
        Text(
          '仅用于学习和研究目的。\n'
          '请遵守 DeepSeek 使用条款。\n'
          'Token 存储在设备安全区域。',
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
      ],
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF30363D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: const Color(0xFF3A82F7), size: 20),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 13)),
        Text(value,
            style: const TextStyle(color: Colors.white, fontSize: 13)),
      ],
    );
  }

  Widget _button(String text, VoidCallback? onPressed,
      {Color? color}) {
    return SizedBox(
      height: 42,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color ?? const Color(0xFF3A82F7),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Text(text, style: const TextStyle(fontSize: 14)),
      ),
    );
  }
}

class _LoginWebView extends StatefulWidget {
  final WebViewController controller;

  const _LoginWebView({super.key, required this.controller});

  @override
  State<_LoginWebView> createState() => _LoginWebViewState();
}

class _LoginWebViewState extends State<_LoginWebView> {
  bool _captured = false;
  bool _balanceCaptured = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        title: const Text('DeepSeek 登录'),
        backgroundColor: const Color(0xFF161B22),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: _balanceCaptured
                ? const Color(0xFF1B5E20)
                : _captured
                    ? const Color(0xFF1565C0)
                    : const Color(0xFF0D1117),
            child: Text(
              _balanceCaptured
                  ? '余额和 Token 已获取，按返回键关闭'
                  : _captured
                      ? 'Token 已获取，正在提取余额...'
                      : '请在下方页面登录 DeepSeek 账号',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
          Expanded(child: WebViewWidget(controller: widget.controller)),
        ],
      ),
    );
  }

  void markCaptured() {
    if (mounted && !_captured) {
      setState(() => _captured = true);
    }
  }

  void markBalanceCaptured() {
    if (mounted && !_balanceCaptured) {
      setState(() => _balanceCaptured = true);
    }
  }
}
