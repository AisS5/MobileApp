import 'package:flutter/material.dart';
import 'dart:ui';
import 'game_model.dart';
import 'cat_lady.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import 'repositories/profile_repo.dart';
import 'controllers/profile_controller.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'http://10.0.2.2:54429',
    //url: 'https://wbvdhxzjcmzlsohsderr.supabase.co',
    publishableKey: 'sb_publishable_IOh-t-a87B1t2r6ROoLrgw_fJ34xVVD',
  );
  final profileRepository = ProfileRepository(supabase);
  final profileController = ProfileController(profileRepository);
  final dependencies = AppDependencies(
    profileRepository: profileRepository,
    profileController: profileController,
  );

  runApp(MyApp(dependencies: dependencies));
}

final supabase = Supabase.instance.client;

void checkConnection() async {
  try{
    await supabase.from('profiles').select().limit(1);
    debugPrint('Supabase connection successful');
  } catch(e){
    debugPrint('Supabase connection failed: $e');
  }
}

class AppDependencies {
  final ProfileRepository profileRepository;
  final ProfileController profileController;

  AppDependencies({
    required this.profileRepository,
    required this.profileController
  });

  void dispose() {
    profileController.dispose();
  }
}

class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      };
}

const List<Game> games = [
      Game(id: 'cat_lady', name: 'Cat Lady'), 
      Game(id: 'scrabble', name: 'Scrabble'), 
      Game(id: 'ticket_to_ride', name: 'Ticket to Ride'), 
    ];

class MyApp extends StatelessWidget {
  final AppDependencies dependencies;
  const MyApp({super.key, required this.dependencies});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Board Game Tracker',
      scrollBehavior: AppScrollBehavior(),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurpleAccent),
        useMaterial3: true,
      ),
      home: StreamBuilder<AuthState>(
        stream: supabase.auth.onAuthStateChange,
        builder: (context, snapshot) {
          final session = snapshot.hasData
              ? snapshot.data!.session
              : supabase.auth.currentSession;
          return session == null ? AuthScreen(dependencies: dependencies) : HomeScreen(dependencies: dependencies);
        },
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final AppDependencies dependencies;
  const HomeScreen({super.key, required this.dependencies});
  @override
  State<HomeScreen> createState() => _HomeScreenState();

}


class _HomeScreenState extends State<HomeScreen>{
  List<Game> displayedGames = [];
  @override
  void initState(){
    super.initState();
    displayedGames = games;
    final controller = widget.dependencies.profileController;
    if (controller.username == null) {
      controller.loadUserProfile();
    }
  }

  void _searchFilter(String query){
    List<Game> filteredGames = [];
    if(query.isEmpty){
      filteredGames = games;
    }else {
      filteredGames = games.where((game)=> game.name.toLowerCase().contains(query.toLowerCase())).toList();
    }
    setState((){
      displayedGames = filteredGames;
    });
  }

  Future<void> _handleSignOut() async {
    try {
      await supabase.auth.signOut();
      widget.dependencies.profileController.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error signing out: $e')),
      );
    }
  }


  @override
  Widget build(BuildContext context){
    final controller = widget.dependencies.profileController;
    return Scaffold(
      appBar: AppBar(
        title: AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            final username = controller.username;
            return Text(username == null ? 'Welcome' : 'Welcome, $username');
          },
          
        ),
        actions: [
          IconButton(
            onPressed: _handleSignOut,
            icon: const Icon(Icons.logout),
          ),
        ],
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              onChanged: (value)=> _searchFilter(value),
              decoration: InputDecoration(
                hintText: 'Search Games...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20.0)
                ), 
              ),
            ),
          ),
          Expanded(
            child: displayedGames.isEmpty ? const Center(
              child: Text('No games found', style: TextStyle(fontSize:18, fontWeight: FontWeight.bold))
            )
            :GridView.builder(
              padding: const EdgeInsets.symmetric( horizontal: 16, vertical: 8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, 
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 3/2
              ),
              itemCount: displayedGames.length,
              itemBuilder: (context, index) {
                return Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)
                  ),
                  child: InkWell(
                    onTap: (){

                      if(displayedGames[index].id == 'cat_lady'){
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const CatLadyScreen()));
                      }
                    },
                    child: Center(
                      child: Text(
                        displayedGames[index].name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,                        
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                   
                );
              },
            ),
          ),
      ],
    ),  
  );
  }
}
  

class AuthScreen extends StatefulWidget { 
  final AppDependencies dependencies;
  const AuthScreen({super.key, required this.dependencies});
  @override 
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>{


  Timer? _debounce;
  String? _usernameErorr;
  bool _isCheckingUsername = false;
  bool _isUsernameAvailable = false;

  void _onUsernameChanged(String value){
    _debounce?.cancel();
    final formatError = UsernameValidCheck.validateFormat(value);
    if(formatError != null){
      setState((){
        _usernameErorr = formatError;
        _isCheckingUsername = false;
        _isUsernameAvailable = false;
      });
      return;
    }
    setState((){
      _usernameErorr = null;
      _isCheckingUsername = true;
      _isUsernameAvailable = false;
    });
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      final candiate = value.trim();
      try{
        final existing = await widget.dependencies.profileRepository.isUsernameTaken(candiate);
        if(!mounted || _nameController.text.trim() != candiate) return;
        setState((){
          _isCheckingUsername = false;
          _isUsernameAvailable = !existing;
          _usernameErorr =  existing ? 'Username taken' : null;
        });
      } catch(_){
        if(!mounted) return;
        setState((){
          _isCheckingUsername = false;
        });
      }
    });
  }

  bool _isSignUp = false;
  bool _isLoading = false; 

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
    
    bool _isDuplicateUsernameError(Object error) {
      if(error is PostgrestException && error.code == '23505'){
        return true;
      }
      final message = error.toString().toLowerCase();
      return message.contains('23505') || message.contains('profile_username_key') || message.contains('duplicate key');
    }

    Future<void> _authenticate() async {
      setState((){
        _isLoading = true;
        _usernameErorr = null;
      });

      try{ 
        if(_isSignUp){ 
          final username = _nameController.text.trim();
          final formatError = UsernameValidCheck.validateFormat(username);
          if(formatError != null){
            if(!mounted) return;
            setState((){
              _usernameErorr = formatError;
              _isCheckingUsername = false;
              _isUsernameAvailable = false;
            });
            return;
          }

          final existing = await widget.dependencies.profileRepository.isUsernameTaken(username);
          if(existing){
            if(!mounted) return;
            setState((){
              _usernameErorr = 'Username taken';
              _isUsernameAvailable = false; 
              _isLoading = false; 
            });
            return;
          }

          await supabase.auth.signUp(email: _emailController.text.trim(), password: _passwordController.text.trim(), data: {'username': username});
        } else {
          await supabase.auth.signInWithPassword(email: _emailController.text.trim(), password: _passwordController.text.trim());
        }
      } catch(e) {
        if(!mounted) return;
        if(_isSignUp && _isDuplicateUsernameError(e)){
          setState(() {
            _usernameErorr = 'Username taken';
            _isUsernameAvailable = false;
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')),);
        }
      } finally {
        if(mounted) {
          setState(()=> _isLoading = false);
        }
      }
    }

    @override
    void dispose(){
      _debounce?.cancel();
      _emailController.dispose();
      _passwordController.dispose();
      _nameController.dispose();
      super.dispose();
    }
  

  @override
  Widget build(BuildContext context){
    return Scaffold(
      appBar: AppBar(
        title: Text(_isSignUp ? 'Sign Up' : 'Sign In'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if(_isSignUp)
                TextField(
                  controller: _nameController,
                  onChanged: _onUsernameChanged,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: 'Username',
                    errorText: _usernameErorr, 
                    suffixIcon: _isCheckingUsername
                      ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : _isUsernameAvailable && _usernameErorr == null
                      ? const Icon(Icons.check_circle, color: Colors.green)
                      : null,
                  ),
                ),
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              TextField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
              ),
              const SizedBox(height: 20),
              _isLoading 
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: _authenticate,
                    child: Text(_isSignUp ? 'Sign Up' : 'Sign In'),
                  ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _isSignUp = !_isSignUp;
                  });
                },
                child: Text(_isSignUp ? 'Already have an account? Sign In' : 'Don\'t have an account? Sign Up'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class UsernameValidCheck {
  static final _usernameRegex = RegExp(r'^[a-zA-Z0-9_]{3,20}$');
  static String? validateFormat(String raw){
    final value = raw.trim();
    if(value.isEmpty){
      return 'Please enter a username';
    }
    if(value.length > 20){
      return 'Username must be fewer than 20 characters';
    }
    if(!_usernameRegex.hasMatch(value)){
    return 'Use only letters, numbers, and underscores';
    }
    return null;
  }
}

class AuthRouter extends StatefulWidget {
  final AppDependencies dependencies;

  const AuthRouter({super.key, required this.dependencies});
  @override 
  State<AuthRouter> createState()=> _AuthRouterState();
}

class _AuthRouterState extends State<AuthRouter> {
  bool _hasNavigated = false;

  @override
  void initState(){
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _hasNavigated) return;
      _hasNavigated = true;

      final session = supabase.auth.currentSession;
      if(session != null){
        await widget.dependencies.profileController.loadUserProfile();
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => session != null
              ? HomeScreen(dependencies: widget.dependencies)
              : AuthScreen(dependencies: widget.dependencies),
        ),
      );
    });

    supabase.auth.onAuthStateChange.listen((data) async {
      if (!mounted) return;
      final event = data.event;

      if (event == AuthChangeEvent.signedIn) {
        await widget.dependencies.profileController.loadUserProfile();
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => HomeScreen(dependencies: widget.dependencies)),
        );
      } else if (event == AuthChangeEvent.signedOut) {
        widget.dependencies.profileController.clear();
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => AuthScreen(dependencies: widget.dependencies)),
        );
      }
    });
  }
    @override
    Widget build(BuildContext context) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    } 
  }

    
