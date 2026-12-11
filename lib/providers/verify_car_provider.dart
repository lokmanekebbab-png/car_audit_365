import 'package:caraudit/api/rest_states.dart';
import 'package:caraudit/providers/auth_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../api/api_endpoints.dart';
import '../api/api.dart';

final verifyCarProvider =
    StateNotifierProvider<VerifyCarProvider, VerifyCarState>((ref) {
  return VerifyCarProvider(VerifyCarState.initial());
});

class VerifyCarProvider extends StateNotifier<VerifyCarState> {
  var plateDistrictCtr = TextEditingController();
  var plateYearCtr = TextEditingController();
  var plateIdentifierCtr = TextEditingController();
  var vinNumberCtr = TextEditingController();

  VerifyCarProvider(super.state);

  void resetFormControllers() {
    plateDistrictCtr.clear();
    plateYearCtr.clear();
    plateIdentifierCtr.clear();
    vinNumberCtr.clear();
  }

  void clearImages() {
    state = state.copyWith(grayCardImages: [], vinImages: [], carImages: []);
  }

  Future<dynamic> verifyCar({
    required String assetCode,
  }) async {
    state = state.copyWith(verifyState: SendingRequest());
    await Api.doGet(
        endPoint: SCAN_ASSET,
        body: {"asset_code": assetCode},
        token: await AuthProvider.getSavedToken(),
        then: (responseData, err) {
          if (err.isEmpty) {
            state = state.copyWith(verifyState: RequestSucceed());
          } else {
            state = state.copyWith(verifyState: RequestFailed(message: err));
            return err;
          }
        });
  }

  void setPlateNumber() {
    state = state.copyWith(
        plateNumber:
            "${plateIdentifierCtr.text} - ${plateYearCtr.text} - ${plateDistrictCtr.text}");
  }

  void setVinNumber() {
    state = state.copyWith(vinNumber: vinNumberCtr.text);
  }

  void setGrayCardImages(List<XFile> images) {
    state = state.copyWith(grayCardImages: images);
  }

  void setVinImages(List<XFile> images) {
    state = state.copyWith(vinImages: images);
  }

  void setCarImages(List<XFile> images) {
    state = state.copyWith(carImages: images);
  }
}

class VerifyCarState {
  VerifyCarState.initial();

  String? plateNumber;
  String? vinNumber;
  List<XFile> grayCardImages = [];
  List<XFile> vinImages = [];
  List<XFile> carImages = [];
  RESTState? verifyState;

  VerifyCarState({
    this.plateNumber,
    this.vinNumber,
    required this.grayCardImages,
    required this.vinImages,
    required this.carImages,
    this.verifyState,
  });

  VerifyCarState copyWith({
    String? plateNumber,
    String? vinNumber,
    List<XFile>? grayCardImages,
    List<XFile>? vinImages,
    List<XFile>? carImages,
    RESTState? verifyState,
  }) {
    return VerifyCarState(
      plateNumber: plateNumber ?? this.plateNumber,
      vinNumber: vinNumber ?? this.vinNumber,
      grayCardImages: grayCardImages ?? this.grayCardImages,
      vinImages: vinImages ?? this.vinImages,
      carImages: carImages ?? this.carImages,
      verifyState: verifyState ?? this.verifyState,
    );
  }
}
