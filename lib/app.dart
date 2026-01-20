import 'dart:async';
import 'dart:developer';

import 'package:after_layout/after_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:provider/provider.dart';
import 'package:spagreen/src/localizations.dart';
import 'package:spagreen/src/services/database_service.dart';
import 'package:spagreen/src/utils/loadingIndicator.dart';
import 'config.dart';
import 'src/models/get_config_model.dart';
import 'src/screen/main_screen.dart';
import 'src/screen/onboard_screen.dart';
import 'src/widgets/interner_issue_dialog.dart';
import 'src/widgets/internet_connectivity.dart';
import 'constants.dart';
import 'src/bloc/auth/registration_bloc.dart';
import 'src/bloc/firebase_auth/firebase_auth_bloc.dart';
import 'src/bloc/phone_auth/phone_auth_bloc.dart';
import 'src/screen/login_screen.dart';
import 'src/server/repository.dart';
import 'src/services/authentication_service.dart';
import 'src/utils/route.dart';
import 'src/utils/localization_helper.dart' as helper;
import 'src/bloc/auth/login_bloc.dart';
import 'src/server/phone_auth_repository.dart';
import 'package:hive_flutter/hive_flutter.dart';

class MyApp extends StatefulWidget {
  static void setLocal(BuildContext context, Locale locale) {
    _MyAppState state = context.findAncestorStateOfType<_MyAppState>()!;
    state.setLocale(locale);
  }

  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with AfterLayoutMixin {
  ConfigModel? getConfigModel;
  bool isFirstSeen = false;
  String? notifyContent;

  Locale? _locale;
  void setLocale(Locale locale) {
    setState(() {
      _locale = locale;
    });
  }

  @override
  void didChangeDependencies() {
    helper.getLocale().then((locale) {
      setState(() {
        _locale = locale;
      });
    });
    super.didChangeDependencies();
  }

  @override
  void initState() {
    printLog("_MyAppState initState");
    Future.delayed(
      Duration(seconds: 1),
      () {
        MyConnectivity.instance.initialise();
        MyConnectivity.instance.myStream.listen((onData) {
          printLog("[_MyAppState] internet issue change: $onData");

          if (MyConnectivity.instance.isIssue(onData)) {
            if (MyConnectivity.instance.isShow == false) {
              MyConnectivity.instance.isShow = true;
              showDialogNotInternet(context).then((onValue) {
                MyConnectivity.instance.isShow = false;
                printLog("[showDialogNotInternet] dialog closed $onValue");
              });
            }
          } else {
            if (MyConnectivity.instance.isShow == true) {
              Navigator.of(context).pop();
              MyConnectivity.instance.isShow = false;
            }
          }
        });
      },
    );

    configOneSignal();
    super.initState();
  }

  @override
  Future<void> afterFirstLayout(BuildContext context) async {
    isFirstSeen = await (checkFirstSeen());
    setState(() {});
  }

  Future checkFirstSeen() async {
    var box = Hive.box('seenBox');
    bool _seen = await box.get("isFirstSeen") ?? false;
    if (_seen) {
      return false;
    } else {
      await box.put("isFirstSeen", true);
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthService>(
          create: (context) => AuthService(),
        ),
        // Provider<DatabaseService>(
        //   create: (context) => DatabaseService(),
        // ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (context) => LoginBloc(Repository())),
          BlocProvider(create: (context) => RegistrationBloc(Repository())),
          BlocProvider(create: (context) => FirebaseAuthBloc(Repository())),
          BlocProvider(
              create: (context) =>
                  PhoneAuthBloc(userRepository: UserRepository())),
        ],
        child: MaterialApp(
          title: "Meet Air",
          debugShowCheckedModeBanner: false,
          routes: Routes.getRoute(),
          supportedLocales: Config.supportedLanguageList,
          locale: _locale,
          localizationsDelegates: [
            MyLocalization.delegate,
            //CountryLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          localeResolutionCallback: (deviceLocale, supportedLocales) {
            for (var locale in supportedLocales) {
              if (locale.languageCode == deviceLocale!.languageCode &&
                  locale.countryCode == deviceLocale.countryCode) {
                return deviceLocale;
              }
            }
            return supportedLocales.first;
          },
          home: RenderFirstScreen(
            isFirstSeen: isFirstSeen,
          ),
        ),
      ),
    );
  }

  Future<void> configOneSignal() async {
    //if (!mounted) return;
    if (!mounted) return;
    //!Previous
    // OneSignal.shared.setLogLevel(OSLogLevel.verbose, OSLogLevel.none);
    // //OneSignal.shared.promptUserForPushNotificationPermission();
    // OneSignal.shared.setRequiresUserPrivacyConsent(true);
    // OneSignal.shared.setNotificationOpenedHandler((openedResult) {});
    // OneSignal.shared.setAppId(Config.oneSignalAppID);
    // // iOS-only method to open launch URLs in Safari when set to false
    // OneSignal.shared.setLaunchURLsInApp(false);
    //!Changes
    // OneSignal.initialize(Config.oneSignalAppID);
    // //show notification content
    // OneSignal.Debug.setLogLevel(OSLogLevel.verbose);
    //!changes
      //!One Signal Configuration
  OneSignal.Debug.setLogLevel(OSLogLevel.verbose);
  OneSignal.initialize(Config.oneSignalAppID);
  OneSignal.Notifications.requestPermission(true);

 OneSignal.User.addObserver((state)async{
	var userState = state.jsonRepresentation();
  // await OneSignal.User.getExternalId();
    log('OneSignal user changed: $userState');
    // final String oneSignalSubscriptionId =  OneSignal.User.pushSubscription.id!;
    // log("The oneSignalSubscriptionId is $oneSignalSubscriptionId");

   await OneSignal.User.pushSubscription.optIn();
   OneSignal.consentRequired(true);
   OneSignal.consentGiven(true);
    OneSignal.User.pushSubscription.addObserver((state) async{
  if (state.current.optedIn) {
  String oneSignalSubscriptionId = state.current.id??"";
  // await spController.saveOneSignalSubscriptionId(oneSignalSubscriptionId);
  // final subsId = await spController.getOneSignalSubscriptionId();
  // if(subsId!=null && subsId!="null"){
  //   await getOneSignalSubscription();
  // }
  // log('OneSignal subsId is: $subsId');
	}
});
});
  }
}

// ignore: must_be_immutable
class RenderFirstScreen extends StatelessWidget {
  bool? isMandatoryLogin = false;
  final bool? isFirstSeen;

  RenderFirstScreen({Key? key, this.isFirstSeen}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<ConfigModel?>(
        future: Repository().getAppConfig(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            ConfigModel? data = DatabaseService().getConfigData();
            print("-----mandatory login: ${data?.appConfig?.mandatoryLogin}");

            return renderFirstScreen(data?.appConfig?.mandatoryLogin ?? false);
          }
          return LoadingIndicator();
        },
      ),
    );
  }

  Widget renderFirstScreen(bool isMandatoryLogin) {
    if (isFirstSeen!) {
      return OnBoardScreen(
        isMandatoryLogin: isMandatoryLogin,
      );
    } else if (isMandatoryLogin) {
      return LoginPage();
     // return Text("-----Login page");
    } else {
      return MainScreen();
       
    }
  }
}
