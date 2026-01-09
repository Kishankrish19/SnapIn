// import 'package:supabase_flutter/supabase_flutter.dart';

// class SupabaseService {
//   final SupabaseClient _client = Supabase.instance.client;

//   // 1. Check if the user already exists in our DB
//   Future<Map<String, dynamic>?> getUserProfile(String email) async {
//     try {
//       final response = await _client
//           .from('profiles')
//           .select()
//           .eq('email', email)
//           .maybeSingle(); // Returns null if not found
//       return response;
//     } catch (e) {
//       print("Error fetching profile: $e");
//       return null;
//     }
//   }

//   // 2. Create a new user profile
//   Future<void> createProfile({
//     required String email,
//     required String phone,
//     required String username,
//   }) async {
//     await _client.from('profiles').insert({
//       'email': email,
//       'phone': phone.replaceAll(' ', ''),
//       'username': username,
//       'created_at': DateTime.now().toIso8601String(),
//     });
//   }

// // 3. The "Find Friends" Logic
//   Future<List<Map<String, dynamic>>> findFriendsFromContacts(List<String> phoneNumbers) async {
//     try {
//       final cleanNumbers = phoneNumbers.map((e) => e.replaceAll(RegExp(r'\D'), '')).toList();

//       final response = await _client
//           .from('profiles')
//           .select('email, username, phone, avatar_url') // <--- ADDED 'email' HERE
//           .inFilter('phone', cleanNumbers);
      
//       return List<Map<String, dynamic>>.from(response);
//     } catch (e) {
//       print("Error finding friends: $e");
//       return [];
//     }
//   }
// }
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  // 1. Get Profile
  Future<Map<String, dynamic>?> getUserProfile(String email) async {
    try {
      final response = await _client.from('profiles').select().eq('email', email).maybeSingle();
      return response;
    } catch (e) { return null; }
  }

  // 2. Create Profile
  Future<void> createProfile({required String email, required String phone, required String username}) async {
    // Sanitize phone: Remove everything except numbers
    final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
    
    await _client.from('profiles').insert({
      'email': email,
      'phone': cleanPhone, 
      'username': username,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // 3. UPDATE PROFILE (Fix for Profile Page)
  Future<void> updateProfile(String email, {String? username, String? dob}) async {
    final updates = <String, dynamic>{};
    if (username != null) updates['username'] = username;
    // Add DOB column to Supabase if you haven't yet, otherwise this line does nothing
    // if (dob != null) updates['dob'] = dob; 

    await _client.from('profiles').update(updates).eq('email', email);
  }

  // 4. DELETE ACCOUNT (Fix for Profile Page)
  Future<void> deleteAccount(String email) async {
    await _client.from('profiles').delete().eq('email', email);
    // Note: This only deletes the profile row. Auth user remains in Google.
  }

  // 5. Find Friends (Improved Normalization)
  Future<List<Map<String, dynamic>>> findFriendsFromContacts(List<String> phoneNumbers) async {
    try {
      // Clean matches: Remove spaces, dashes, +, and ()
      // We look for the LAST 10 digits to avoid country code issues (+91 vs 0)
      final cleanNumbers = phoneNumbers.map((e) {
        String digits = e.replaceAll(RegExp(r'\D'), '');
        if (digits.length > 10) return digits.substring(digits.length - 10);
        return digits;
      }).toList();

      // We fetch ALL profiles (inefficient for millions, fine for now) to match the last 10 digits
      // Supabase doesn't support "endsWith" in lists easily, so we fetch phones and filter in Dart for MVP
      final response = await _client.from('profiles').select('email, username, phone, avatar_url');
      
      final List<Map<String, dynamic>> matches = [];
      for (var user in response) {
        String dbPhone = (user['phone'] as String).replaceAll(RegExp(r'\D'), '');
        if (dbPhone.length > 10) dbPhone = dbPhone.substring(dbPhone.length - 10);
        
        if (cleanNumbers.contains(dbPhone)) {
          matches.add(user);
        }
      }
      
      return matches;
    } catch (e) {
      print("Error finding friends: $e");
      return [];
    }
  }

  // 6. Add Friend / Get Friends (Keep existing)
  Future<void> addFriend(String myEmail, String friendEmail) async {
    final existing = await _client.from('friendships').select().match({'user_email': myEmail, 'friend_email': friendEmail}).maybeSingle();
    if (existing == null) {
      await _client.from('friendships').insert({'user_email': myEmail, 'friend_email': friendEmail});
      await _client.from('friendships').insert({'user_email': friendEmail, 'friend_email': myEmail});
    }
  }

  Future<List<Map<String, dynamic>>> getMyFriends(String myEmail) async {
    final response = await _client.from('friendships').select('friend_email').eq('user_email', myEmail);
    List<String> friendEmails = List<String>.from(response.map((e) => e['friend_email']));
    if (friendEmails.isEmpty) return [];
    final profiles = await _client.from('profiles').select().inFilter('email', friendEmails);
    return List<Map<String, dynamic>>.from(profiles);
  }
}