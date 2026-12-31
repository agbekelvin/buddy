import 'dart:async';
import 'dart:convert';
import 'package:webview_flutter/webview_flutter.dart';

/// Runs Python or JavaScript in a hidden WebView and returns what it printed.
Future<String> runCode(String language, String code) async {
  final done = Completer<String>();
  final web = WebViewController();
  await web.setJavaScriptMode(JavaScriptMode.unrestricted);
  await web.addJavaScriptChannel('Out', onMessageReceived: (m) {
    if (!done.isCompleted) done.complete(m.message);
  });
  // The code may load Python from the CDN, but may not open other sites.
  await web.setNavigationDelegate(NavigationDelegate(
      onNavigationRequest: (r) => r.url.startsWith('http') ? NavigationDecision.prevent : NavigationDecision.navigate));
  final source = jsonEncode(code).replaceAll('<', '\\u003c');
  final python = language.toLowerCase().startsWith('py');
  final body = python
      ? 'const py=await loadPyodide();py.setStdout({batched:add});py.setStderr({batched:add});await py.loadPackagesFromImports($source);await py.runPythonAsync($source);'
      : 'console.log=console.error=(...a)=>add(a.join(" "));const r=await (0,eval)($source);if(r!==undefined)add(String(r));';
  await web.loadHtmlString(
      '<meta http-equiv="Content-Security-Policy" content="default-src \'unsafe-inline\' \'unsafe-eval\' https://cdn.jsdelivr.net">'
      '${python ? '<script src="https://cdn.jsdelivr.net/pyodide/v0.26.4/full/pyodide.js"></script>' : ''}'
      '<script>let out="";const add=t=>out+=t+"\\n";(async()=>{try{$body}catch(e){add(String(e))}Out.postMessage(out.slice(0,4000)||"(no output)")})()</script>');
  return done.future.timeout(const Duration(seconds: 60), onTimeout: () => 'The code took longer than 60 seconds.');
}
