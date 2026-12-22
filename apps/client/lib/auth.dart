import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';

const _key = 'AIzaSyDmt3II-h7ntpCT_hb8iBGM_9qhQXiBTgo';
const _db = 'https://gen-lang-client-0879711949-default-rtdb.firebaseio.com';
const _webClient =
    '63144478954-410lven0ro94b6k9o488hoo23q93qma8.apps.googleusercontent.com';
const _store = FlutterSecureStorage();

class Session {
  const Session(this.uid, this.email, this.token);
  final String uid, email, token;
}

class Unverified implements Exception {
  const Unverified(this.email, this.token);
  final String email, token;
}

const _desktopId = String.fromEnvironment('GOOGLE_DESKTOP_ID');
const _desktopSecret = String.fromEnvironment('GOOGLE_DESKTOP_SECRET');

const _messages = {
  'EMAIL_EXISTS': 'This email already has an account. Sign in instead.',
  'INVALID_LOGIN_CREDENTIALS': 'Wrong email or password.',
  'WEAK_PASSWORD': 'Use at least 6 characters.',
  'INVALID_EMAIL': 'Enter a valid email address.',
  'TOO_MANY_ATTEMPTS': 'Too many tries. Wait a few minutes.',
  'OPERATION_NOT_ALLOWED': 'This sign-in method is not enabled in Firebase.',
};

Future<dynamic> _send(String method, String url,
    {Object? body, bool form = false}) async {
  final http = HttpClient();
  try {
    final r = await http.openUrl(method, Uri.parse(url));
    if (body != null) {
      r.headers.contentType = form
          ? ContentType('application', 'x-www-form-urlencoded')
          : ContentType.json;
      r.write(form ? body : jsonEncode(body));
    }
    final res = await r.close();
    final data = jsonDecode(await res.transform(utf8.decoder).join());
    if (res.statusCode >= 300) {
      final error = data['error'];
      final code = '${error is Map ? error['message'] : error}';
      throw Exception(_messages.entries
          .where((m) => code.startsWith(m.key))
          .map((m) => m.value)
          .firstOrNull ?? code);
    }
    return data;
  } finally {
    http.close();
  }
}

Future<dynamic> _auth(String action, Map<String, Object?> body) => _send('POST',
    'https://identitytoolkit.googleapis.com/v1/accounts:$action?key=$_key',
    body: body);

Future<void> _saveProfile(Session s, String name) async {
  final url = '$_db/users/${s.uid}.json?auth=${s.token}';
  if (await _send('GET', url) != null) return;
  await _send('PUT', url, body: {
    'name': name,
    'email': s.email,
    'createdAt': {'.sv': 'timestamp'},
    'termsAcceptedAt': {'.sv': 'timestamp'},
  });
}

Future<Session> _keep(Map<String, dynamic> d) async {
  await _store.write(key: 'refresh', value: d['refreshToken'] as String);
  return Session(d['localId'], d['email'], d['idToken']);
}

Future<void> sendVerification(String token) =>
    _auth('sendOobCode', {'requestType': 'VERIFY_EMAIL', 'idToken': token});

Future<void> _trySave(Session s, String name) async {
  try {
    await _saveProfile(s, name);
  } catch (_) {
    // Retried at the next sign-in; must not block the verification step.
  }
}

/// Creates the account and returns the token used to resend the link.
Future<String> signUp(String name, String email, String password) async {
  final d = await _auth('signUp',
      {'email': email, 'password': password, 'returnSecureToken': true});
  await _trySave(Session(d['localId'], email, d['idToken']), name);
  return d['idToken'] as String;
}

Future<Session> signIn(String email, String password) async {
  final d = await _auth('signInWithPassword',
      {'email': email, 'password': password, 'returnSecureToken': true});
  final info = await _auth('lookup', {'idToken': d['idToken']});
  if (info['users'][0]['emailVerified'] != true) {
    throw Unverified(email, d['idToken']);
  }
  final session = await _keep(d);
  await _trySave(session, '');
  return session;
}

Future<void> resetPassword(String email) =>
    _auth('sendOobCode', {'requestType': 'PASSWORD_RESET', 'email': email});

Future<String> _desktopGoogleToken() async {
  if (_desktopId.isEmpty) {
    throw Exception('Google sign-in on Windows is not set up yet. Use email.');
  }
  final random = Random.secure();
  String secret() => base64Url
      .encode(List.generate(48, (_) => random.nextInt(256)))
      .replaceAll('=', '');
  final verifier = secret(), state = secret();
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  try {
    final redirect = 'http://127.0.0.1:${server.port}';
    final url = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
      'client_id': _desktopId,
      'redirect_uri': redirect,
      'response_type': 'code',
      'scope': 'openid email profile',
      'state': state,
      'code_challenge_method': 'S256',
      'code_challenge': base64Url
          .encode(sha256.convert(ascii.encode(verifier)).bytes)
          .replaceAll('=', ''),
    });
    await Process.start(
        'rundll32', ['url.dll,FileProtocolHandler', url.toString()]);
    final request = await server
        .firstWhere((r) => r.uri.queryParameters['state'] == state)
        .timeout(const Duration(minutes: 3));
    final code = request.uri.queryParameters['code'];
    request.response.write('You can close this tab and return to Open Bot.');
    await request.response.close();
    if (code == null) throw Exception('Google sign-in was cancelled.');
    final d = await _send('POST', 'https://oauth2.googleapis.com/token',
        form: true,
        body: Uri(queryParameters: {
          'client_id': _desktopId,
          'client_secret': _desktopSecret,
          'code': code,
          'code_verifier': verifier,
          'redirect_uri': redirect,
          'grant_type': 'authorization_code',
        }).query);
    return d['id_token'] as String;
  } finally {
    await server.close(force: true);
  }
}

Future<Session> signInWithGoogle() async {
  final String? idToken;
  if (Platform.isAndroid) {
    await GoogleSignIn.instance.initialize(serverClientId: _webClient);
    final account = await GoogleSignIn.instance.authenticate();
    idToken = account.authentication.idToken;
  } else {
    idToken = await _desktopGoogleToken();
  }
  final d = await _auth('signInWithIdp', {
    'postBody': 'id_token=$idToken&providerId=google.com',
    'requestUri': 'http://localhost',
    'returnSecureToken': true,
  });
  final session = await _keep(d);
  await _trySave(session, d['displayName'] as String? ?? '');
  return session;
}

Future<Session?> restore() async {
  final refresh = await _store.read(key: 'refresh');
  if (refresh == null) return null;
  final d = await _send(
      'POST', 'https://securetoken.googleapis.com/v1/token?key=$_key',
      body: 'grant_type=refresh_token&refresh_token=$refresh', form: true);
  final info = await _auth('lookup', {'idToken': d['id_token']});
  return Session(d['user_id'], info['users'][0]['email'], d['id_token']);
}

Future<void> signOut() => _store.delete(key: 'refresh');

Future<void> deleteAccount(Session s) async {
  await _send('DELETE', '$_db/users/${s.uid}.json?auth=${s.token}');
  await _auth('delete', {'idToken': s.token});
  await signOut();
}
