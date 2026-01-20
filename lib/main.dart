import 'dart:developer';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:spagreen/config.dart';
import 'package:spagreen/src/models/get_config_model.dart';
import 'package:spagreen/src/services/database_service.dart';
import 'app.dart';
import 'dart:io';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  // await Firebase.initializeApp();
    await Firebase.initializeApp(
  options: FirebaseOptions(
    apiKey: "AIzaSyCTjW8pxpdkxtKLPjPsvavcFv1AXME9F3Y",
    appId: "1:718287711641:android:369647cb0ed6ce67887708",
    messagingSenderId: "718287711641",
    projectId: "meetair-736a5",
    storageBucket: "meetair-736a5.appspot.com",
  ),
);
  await DatabaseService().initHiveDatabase();
  //await Repository().getAppConfig();
  await MobileAds.instance.initialize();
  //configOneSignal();
  runApp(MyApp());
}

void configOneSignal() async {
  //!Previous
  //if (!mounted) return;
  // OneSignal.shared.setLogLevel(OSLogLevel.verbose, OSLogLevel.none);
  // OneSignal.shared.promptUserForPushNotificationPermission();
  // OneSignal.shared.setRequiresUserPrivacyConsent(
  //     await OneSignal.shared.userProvidedPrivacyConsent());
  // OneSignal.shared.setNotificationWillShowInForegroundHandler((event) {
  //   event.complete(event.notification);
  // });
  // OneSignal.shared
  //     .setNotificationOpenedHandler((OSNotificationOpenedResult result) {});
  // OneSignal.shared.setPermissionObserver((OSPermissionStateChanges changes) {});
  // OneSignal.shared
  //     .setInAppMessageClickedHandler((OSInAppMessageAction action) {});
  // await OneSignal.shared.setAppId(Config.oneSignalAppID);
  //!Changes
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

String? getAppId(AdsConfig adsConfig) {
  if (Platform.isIOS) {
    print(adsConfig.admobAppId);
    return adsConfig.admobAppId;
  } else if (Platform.isAndroid) {
    return adsConfig.admobAppId;
  }
  return null;
}
