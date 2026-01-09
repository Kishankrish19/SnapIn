// import 'package:flutter/material.dart';
// import 'package:flutter_contacts/flutter_contacts.dart';
// import 'package:snapin/supabase_service.dart';
// import 'package:url_launcher/url_launcher.dart';
// import 'package:permission_handler/permission_handler.dart';

// class FriendsScreen extends StatefulWidget {
//   const FriendsScreen({super.key});

//   @override
//   State<FriendsScreen> createState() => _FriendsScreenState();
// }

// class _FriendsScreenState extends State<FriendsScreen> {
//   final SupabaseService _supabaseService = SupabaseService();
  
//   // Data Sources
//   List<Contact> _allContacts = []; // The full raw list
//   List<Contact> _filteredInviteList = []; // The list we actually show
//   List<Map<String, dynamic>> _onSnapIn = [];
//   bool _isLoading = true;

//   // Search Controller
//   final TextEditingController _searchController = TextEditingController();

//   @override
//   void initState() {
//     super.initState();
//     _fetchContacts();
//   }

//   void _filterContacts(String query) {
//     if (query.isEmpty) {
//       setState(() {
//         _filteredInviteList = _allContacts.where((c) => 
//            // Re-apply the logic to only show people NOT on SnapIn
//            // (Simplified for this example: We filter the already processed list)
//            !_onSnapIn.any((u) => u['phone'] == c.phones.firstOrNull?.number.replaceAll(RegExp(r'\D'), ''))
//         ).toList();
//       });
//       return;
//     }

//     setState(() {
//       _filteredInviteList = _filteredInviteList.where((contact) {
//         final name = contact.displayName.toLowerCase();
//         final phone = contact.phones.isNotEmpty ? contact.phones.first.number : "";
//         return name.contains(query.toLowerCase()) || phone.contains(query);
//       }).toList();
//     });
//   }

//   Future<void> _fetchContacts() async {
//     if (!await FlutterContacts.requestPermission(readonly: true)) {
//       setState(() => _isLoading = false);
//       return;
//     }

//     final contacts = await FlutterContacts.getContacts(withProperties: true);
    
//     // Extract numbers to check Supabase
//     List<String> allPhoneNumbers = [];
//     for (var contact in contacts) {
//       if (contact.phones.isNotEmpty) {
//         String raw = contact.phones.first.number;
//         allPhoneNumbers.add(raw.replaceAll(RegExp(r'\D'), '')); 
//       }
//     }

//     final registeredUsers = await _supabaseService.findFriendsFromContacts(allPhoneNumbers);
//     final registeredPhones = registeredUsers.map((u) => u['phone']).toSet();

//     List<Contact> inviteList = [];
//     for (var contact in contacts) {
//       if (contact.phones.isEmpty) continue;
//       String cleanNum = contact.phones.first.number.replaceAll(RegExp(r'\D'), '');
//       if (!registeredPhones.contains(cleanNum)) {
//         inviteList.add(contact);
//       }
//     }

//     if (mounted) {
//       setState(() {
//         _allContacts = contacts; // Keep ref to everyone
//         _onSnapIn = registeredUsers;
//         _filteredInviteList = inviteList; // Initial view is full invite list
//         _isLoading = false;
//       });
//     }
//   }

//   Future<void> _inviteFriend(String phoneNumber) async {
//     const String message = "Join me on SnapIn! https://snapin.app";
//     final Uri whatsappUrl = Uri.parse("whatsapp://send?phone=$phoneNumber&text=${Uri.encodeComponent(message)}");
//     if (await canLaunchUrl(whatsappUrl)) {
//       await launchUrl(whatsappUrl);
//     } else {
//       final Uri smsUrl = Uri.parse("sms:$phoneNumber?body=${Uri.encodeComponent(message)}");
//       if (await canLaunchUrl(smsUrl)) await launchUrl(smsUrl);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return DefaultTabController(
//       length: 2,
//       child: Scaffold(
//         backgroundColor: Colors.black,
//         appBar: AppBar(
//           title: const Text("NETWORK", style: TextStyle(fontFamily: "Courier", color: Colors.white, letterSpacing: 2)),
//           backgroundColor: Colors.black,
//           iconTheme: const IconThemeData(color: Colors.white),
//           bottom: const TabBar(
//             indicatorColor: Colors.white,
//             tabs: [
//               Tab(icon: Icon(Icons.check_circle_outline), text: "CONNECTED"),
//               Tab(icon: Icon(Icons.search), text: "INVITE"),
//             ],
//           ),
//         ),
//         body: _isLoading
//             ? const Center(child: CircularProgressIndicator(color: Colors.white))
//             : TabBarView(
//                 children: [
//                   // TAB 1: CONNECTED
//                   _onSnapIn.isEmpty 
//                     ? const Center(child: Text("No friends yet.", style: TextStyle(color: Colors.grey, fontFamily: "Courier")))
//                     : ListView.builder(
//                         itemCount: _onSnapIn.length,
//                         itemBuilder: (context, index) {
//                           final user = _onSnapIn[index];
//                           return ListTile(
//                             leading: CircleAvatar(backgroundColor: Colors.white24, child: Text(user['username'][0])),
//                             title: Text(user['username'], style: const TextStyle(color: Colors.white)),
//                             subtitle: Text(user['phone'], style: const TextStyle(color: Colors.grey)),
//                           );
//                         },
//                       ),

//                   // TAB 2: SEARCH & INVITE
//                   Column(
//                     children: [
//                       // SEARCH BAR
//                       Padding(
//                         padding: const EdgeInsets.all(10.0),
//                         child: TextField(
//                           controller: _searchController,
//                           onChanged: _filterContacts, // <--- Live Search
//                           style: const TextStyle(color: Colors.white, fontFamily: "Courier"),
//                           decoration: InputDecoration(
//                             hintText: "Search contacts...",
//                             hintStyle: const TextStyle(color: Colors.white54),
//                             prefixIcon: const Icon(Icons.search, color: Colors.white54),
//                             filled: true,
//                             fillColor: Colors.white10,
//                             border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
//                           ),
//                         ),
//                       ),
//                       // LIST
//                       Expanded(
//                         child: ListView.builder(
//                           itemCount: _filteredInviteList.length,
//                           itemBuilder: (context, index) {
//                             final contact = _filteredInviteList[index];
//                             return ListTile(
//                               title: Text(contact.displayName, style: const TextStyle(color: Colors.white70, fontFamily: "Courier")),
//                               subtitle: Text(contact.phones.first.number, style: const TextStyle(color: Colors.grey, fontSize: 12)),
//                               trailing: IconButton(
//                                 icon: const Icon(Icons.share, color: Colors.greenAccent),
//                                 onPressed: () => _inviteFriend(contact.phones.first.number),
//                               ),
//                             );
//                           },
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//       ),
//     );
//   }
// }


import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:snapin/supabase_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:google_sign_in/google_sign_in.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  GoogleSignInAccount? _currentUser;
  
  List<Contact> _allContacts = [];
  List<Contact> _filteredInviteList = [];
  List<Map<String, dynamic>> _discoveredUsers = []; 
  Set<String> _alreadyFriendsEmails = {};
  bool _isLoading = true;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _currentUser = _googleSignIn.currentUser ?? await _googleSignIn.signInSilently();
    if (_currentUser != null) {
      await _fetchFriendsStatus();
      await _fetchContacts();
    }
  }

  Future<void> _fetchFriendsStatus() async {
    final friends = await _supabaseService.getMyFriends(_currentUser!.email);
    setState(() {
      _alreadyFriendsEmails = friends.map((e) => e['email'] as String).toSet();
    });
  }

  void _filterContacts(String query) {
    if (query.isEmpty) {
      setState(() {
        _filteredInviteList = _allContacts.where((c) {
           String cleanNum = c.phones.firstOrNull?.number.replaceAll(RegExp(r'\D'), '') ?? "";
           return !_discoveredUsers.any((u) => u['phone'] == cleanNum);
        }).toList();
      });
      return;
    }
    setState(() {
      _filteredInviteList = _filteredInviteList.where((contact) {
        final name = contact.displayName.toLowerCase();
        final phone = contact.phones.isNotEmpty ? contact.phones.first.number : "";
        return name.contains(query.toLowerCase()) || phone.contains(query);
      }).toList();
    });
  }

  Future<void> _fetchContacts() async {
    if (!await FlutterContacts.requestPermission(readonly: true)) {
      setState(() => _isLoading = false);
      return;
    }
    final contacts = await FlutterContacts.getContacts(withProperties: true);
    
    List<String> allPhoneNumbers = [];
    for (var contact in contacts) {
      if (contact.phones.isNotEmpty) {
        allPhoneNumbers.add(contact.phones.first.number.replaceAll(RegExp(r'\D'), '')); 
      }
    }

    final registeredUsers = await _supabaseService.findFriendsFromContacts(allPhoneNumbers);
    registeredUsers.removeWhere((u) => u['email'] == _currentUser?.email);

    if (mounted) {
      setState(() {
        _allContacts = contacts;
        _discoveredUsers = registeredUsers;
        _isLoading = false;
        _filterContacts(""); 
      });
    }
  }

  Future<void> _connectFriend(Map<String, dynamic> user) async {
    await _supabaseService.addFriend(_currentUser!.email, user['email']);
    setState(() => _alreadyFriendsEmails.add(user['email']));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Connected with ${user['username']}!")));
  }

// ... inside _FriendsScreenState ...

  Future<void> _inviteFriend(String phoneNumber) async {
    // TODO: Replace 'YOUR_GITHUB_USERNAME' and 'REPO_NAME' with yours
    const String githubUrl = "https://github.com/kishankrish19/SnapIn/releases/latest";
    
    final String message = "I'm using SnapIn. Join my private network. Download the app here: $githubUrl";
    
    final Uri whatsappUrl = Uri.parse("whatsapp://send?phone=$phoneNumber&text=${Uri.encodeComponent(message)}");
    
    try {
      if (await canLaunchUrl(whatsappUrl)) {
        await launchUrl(whatsappUrl);
      } else {
        final Uri smsUrl = Uri.parse("sms:$phoneNumber?body=${Uri.encodeComponent(message)}");
        if (await canLaunchUrl(smsUrl)) await launchUrl(smsUrl);
      }
    } catch (e) { print(e); }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          title: const Text("NETWORK", style: TextStyle(fontFamily: "Courier", color: Colors.white, letterSpacing: 2)),
          backgroundColor: Colors.black,
          iconTheme: const IconThemeData(color: Colors.white),
          bottom: const TabBar(
            indicatorColor: Colors.white,
            tabs: [
              Tab(icon: Icon(Icons.hub), text: "DISCOVER"),
              Tab(icon: Icon(Icons.share), text: "INVITE"),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Colors.white))
            : TabBarView(
                children: [
                  // TAB 1: DISCOVER
                  _discoveredUsers.isEmpty 
                    ? const Center(child: Text("No contacts on SnapIn yet.", style: TextStyle(color: Colors.grey, fontFamily: "Courier")))
                    : ListView.builder(
                        itemCount: _discoveredUsers.length,
                        itemBuilder: (context, index) {
                          final user = _discoveredUsers[index];
                          final bool isConnected = _alreadyFriendsEmails.contains(user['email']);
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.white24,
                              child: Text(user['username'][0].toUpperCase(), style: const TextStyle(color: Colors.white)),
                            ),
                            title: Text(user['username'], style: const TextStyle(color: Colors.white, fontFamily: "Courier", fontWeight: FontWeight.bold)),
                            subtitle: Text(user['phone'], style: const TextStyle(color: Colors.grey, fontSize: 12)),
                            trailing: isConnected
                                ? const Icon(Icons.check_circle, color: Colors.green)
                                : ElevatedButton(
                                    onPressed: () => _connectFriend(user),
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
                                    child: const Text("CONNECT", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                                  ),
                          );
                        },
                      ),
                  // TAB 2: INVITE
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(10.0),
                        child: TextField(
                          controller: _searchController,
                          onChanged: _filterContacts,
                          style: const TextStyle(color: Colors.white, fontFamily: "Courier"),
                          decoration: InputDecoration(
                            hintText: "Search contacts...",
                            hintStyle: const TextStyle(color: Colors.white54),
                            prefixIcon: const Icon(Icons.search, color: Colors.white54),
                            filled: true,
                            fillColor: Colors.white10,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          itemCount: _filteredInviteList.length,
                          itemBuilder: (context, index) {
                            final contact = _filteredInviteList[index];
                            final phone = contact.phones.firstOrNull?.number ?? "";
                            return ListTile(
                              title: Text(contact.displayName, style: const TextStyle(color: Colors.white70, fontFamily: "Courier")),
                              subtitle: Text(phone, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                              trailing: IconButton(
                                icon: const Icon(Icons.send_to_mobile, color: Colors.blueAccent),
                                onPressed: () => _inviteFriend(phone),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}