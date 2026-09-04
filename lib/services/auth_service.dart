// class AuthService {

//   final _supabase = Supabase.instance.client;

//   Future<AuthResponse> signUp({
//     required String email,
//     required String password,
//     required String username,
//   }) async {
//     return await _supabase.auth.signUp(
//       email: email,
//       password: password,
//       data: {
//         'username': username,
//       },
//       emailRedirectTo:
//           'io.deerbookclub://login-callback/',
//     );
//   }

//   Future<AuthResponse> login({
//     required String email,
//     required String password,
//   }) async {
//     return await _supabase.auth.signInWithPassword(
//       email: email,
//       password: password,
//     );
//   }

//   Future<void> logout() async {
//     await _supabase.auth.signOut();
//   }
// }