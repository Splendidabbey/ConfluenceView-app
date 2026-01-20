import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// import 'package:jitsi_meet/jitsi_meet.dart';
import 'package:jitsi_meet_flutter_sdk/jitsi_meet_flutter_sdk.dart';
import 'package:provider/provider.dart';
import 'package:spagreen/src/models/get_config_model.dart';
import 'package:spagreen/src/models/meeting_mode.dart';
import 'package:spagreen/src/server/repository.dart';
import 'package:spagreen/src/services/authentication_service.dart';
import 'package:spagreen/src/services/database_service.dart';
import 'package:spagreen/src/style/theme.dart';
import 'package:spagreen/src/utils/ad_helper.dart';
import 'package:spagreen/src/utils/app_tags.dart';
import 'package:spagreen/src/utils/edit_text_utils.dart';
import 'package:spagreen/src/utils/jitsi_meet_utils.dart';
import 'package:spagreen/src/utils/loadingIndicator.dart';
import 'package:spagreen/src/utils/validators.dart';
import '../button_widget.dart';
import '../utils/localization_helper.dart' as helper;

class JoinMeeting extends StatefulWidget {
  @override
  _JoinMeetingState createState() => _JoinMeetingState();
}

class _JoinMeetingState extends State<JoinMeeting> {
  final _joinMeetingFormkey = GlobalKey<FormState>();
  Random _rnd = Random();
  TextEditingController meetingIDController = new TextEditingController();
  TextEditingController nickNameController = new TextEditingController();
  MeetingModel? joinMeetingResponse;
  bool isLoading = false;
  InterstitialAd? _interstitialAd;
 //!Previous
  // @override
  // void initState() {
  //   super.initState();
  //   JitsiMeet.addListener(JitsiMeetingListener(
  //       onConferenceWillJoin: JitsiMeetUtils().onConferenceWillJoin,
  //       onConferenceJoined: JitsiMeetUtils().onConferenceJoined,
  //       onConferenceTerminated: JitsiMeetUtils().onConferenceTerminated,
  //       onError: JitsiMeetUtils().onError));

  //   _loadInterstitialAd();
  // }
  final JitsiMeet _jitsiMeet = JitsiMeet();
  //!Changes
   @override
  void initState() {
    super.initState();

    AppConfig? appConfig = DatabaseService().getConfigData()?.appConfig;
    // meetingPrefix = appConfig?.meetingPrefix;
    // randomMeetingCode = meetingPrefix! + getRandomString(9);
    joinMeeting();
    _loadInterstitialAd();
  }

  Future<void> joinMeeting() async {
    await _jitsiMeet.join(JitsiMeetConferenceOptions(
      room: "",
      configOverrides: {
        "startWithAudioMuted": false,
        "startWithVideoMuted": false,
      },
      featureFlags: {
        "welcomepage.enabled": false,
      },
    ));
  }
  void _loadInterstitialAd() {
    InterstitialAd.load(
        adUnitId: AdHelper.interstitialAdUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            ad.fullScreenContentCallback = FullScreenContentCallback(
              onAdDismissedFullScreenContent: (ad) {
                joinMeetingFunction();
              },
            );
            setState(() {
              _interstitialAd = ad;
            });
          },
          onAdFailedToLoad: (error) =>
              debugPrint('Failed to load an interstitial ad: ${error.message}'),
        ));
  }

  void dispose() {
    super.dispose();
    _interstitialAd?.dispose();
    // JitsiMeet.closeMeeting();
    
  }

  @override
  Widget build(BuildContext context) {
    final AuthService authService = Provider.of<AuthService>(context);
    double screnWidth = MediaQuery.of(context).size.width;
    return Stack(
      alignment: Alignment.center,
      children: <Widget>[
        joinMeetingCard(screnWidth, authService),
        if (isLoading) spinkit,
      ],
    );
  }

  /*Join Meeting Widget*/
  Widget joinMeetingCard(double screnWidth, AuthService authService) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Container(
            child: Padding(
                padding: const EdgeInsets.only(
                    left: 20, top: 40, bottom: 50, right: 20),
                child: Form(
                  key: _joinMeetingFormkey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        helper.getTranslated(context, AppTags.joinAMeeting)!,
                        style: CustomTheme.displayTextBoldPrimaryColor,
                      ),
                      SizedBox(
                        height: 30.0,
                      ),
                      EditTextUtils().getCustomEditTextField(
                          hintValue:
                              helper.getTranslated(context, AppTags.meetingID),
                          controller: meetingIDController,
                          prefixWidget: Image.asset(
                            'assets/images/common/hash.png',
                            width: 12,
                            height: 16,
                            scale: 3,
                          ),
                          keyboardType: TextInputType.text,
                          style: CustomTheme.textFieldTitle,
                          suffixWidget: GestureDetector(
                              onTap: () async {
                                ClipboardData? data =
                                    await (Clipboard.getData('text/plain'));
                                meetingIDController.text = data?.text ?? '';
                                meetingIDController.selection =
                                    TextSelection.fromPosition(TextPosition(
                                        offset:
                                            meetingIDController.text.length));
                              },
                              child: Icon(
                                Icons.content_paste,
                                color: CustomTheme.primaryColor,
                              )),
                          validator: (value) {
                            return validateNotEmpty(value);
                          }),
                      SizedBox(height: 22),
                      EditTextUtils().getCustomEditTextField(
                        hintValue:
                            helper.getTranslated(context, AppTags.yourNickName),
                        controller: nickNameController,
                        prefixWidget: Padding(
                          padding: const EdgeInsets.only(left: 9),
                          child: Image.asset(
                            'assets/images/common/person.png',
                            width: 16,
                            scale: 3,
                          ),
                        ),
                        keyboardType: TextInputType.text,
                        style: CustomTheme.textFieldTitle,
                      ),
                      SizedBox(height: 22),
                      GestureDetector(
                          onTap: () async {
                            if (_joinMeetingFormkey.currentState!.validate()) {
                              if (_interstitialAd != null &&
                                  _rnd.nextInt(100).isEven) {
                                //after ads close joninMeetingFunction will be called from handleAdMobEvent
                                _interstitialAd?.show();
                              } else {
                                // If interstitialAd has not loaded due to any reason simply load hostMeeting Function
                                joinMeetingFunction();
                              }
                            }
                            // interstitialAd.isLoaded && _rnd.nextInt(100).isEven;
                            //    interstitialAd.show();
                          },
                          child: HelpMe().submitButton(
                            screnWidth,
                            helper.getTranslated(context, AppTags.joinNow)!,
                          )),
                    ],
                  ),
                )),
            decoration: new BoxDecoration(
              borderRadius: BorderRadius.all(Radius.circular(10.0)),
              boxShadow: CustomTheme.boxShadow,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  joinMeetingFunction() async {
    final AuthService authService =
        Provider.of<AuthService>(context, listen: false);
    if (_joinMeetingFormkey.currentState!.validate()) {
      setState(() {
        isLoading = true;
      });
      String? userId =
          authService.getUser() != null ? authService.getUser()!.userId : "0";
      //0 is default user id when app is free mode
      joinMeetingResponse = await Repository().joinMeeting(
          meetingCode: meetingIDController.value.text,
          userId: userId,
          nickName: nickNameController.value.text);
      setState(() {
        isLoading = false;
      });
      if (joinMeetingResponse != null)
        JitsiMeetUtils().joinMeeting(
            roomCode: meetingIDController.value.text,
            nameText: nickNameController.value.text);
    }
  }
}
