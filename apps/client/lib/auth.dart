import 'dart:convert';
import 'dart:io';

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
      throw Exception(error is Map ? error['message'] : error);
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

Future<void> _verifyMail(String token) =>
    _auth('sendOobCode', {'requestType': 'VERIFY_EMAIL', 'idToken': token});

Future<void> signUp(String name, String email, String password) async {
  final d = await _auth('signUp',
      {'email': email, 'password': password, 'returnSecureToken': true});
  await _verifyMail(d['idToken']);
  await _saveProfile(Session(d['localId'], email, d['idToken']), name);
}

Future<Session> signIn(String email, String password) async {
  final d = await _auth('signInWithPassword',
      {'email': email, 'password': password, 'returnSecureToken': true});
  final info = await _auth('lookup', {'idToken': d['idToken']});
  if (info['users'][0]['emailVerified'] != true) {
    await _verifyMail(d['idToken']);
    throw Exception('Verify your email first. We sent you a new link.');
  }
  return _keep(d);
}

Future<void> resetPassword(String email) =>
    _auth('sendOobCode', {'requestType': 'PASSWORD_RESET', 'email': email});

Future<Session> signInWithGoogle() async {
  await GoogleSignIn.instance.initialize(serverClientId: _webClient);
  final account = await GoogleSignIn.instance.authenticate();
  final d = await _auth('signInWithIdp', {
    'postBody':
        'id_token=${account.authentication.idToken}&providerId=google.com',
    'requestUri': 'http://localhost',
    'returnSecureToken': true,
  });
  final session = await _keep(d);
  await _saveProfile(session, account.displayName ?? '');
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
