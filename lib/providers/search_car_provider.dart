import 'package:caraudit/api/rest_states.dart';
import 'package:caraudit/providers/auth_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_endpoints.dart';
import '../api/api.dart';

final searchCarProvider =
    StateNotifierProvider<SearchCarProvider, VerifyCarState>((ref) {
  return SearchCarProvider(VerifyCarState.initial());
});

class SearchCarProvider extends StateNotifier<VerifyCarState> {
  var plateDistrictCtr = TextEditingController();
  var plateYearCtr = TextEditingController();
  var plateIdentifierCtr = TextEditingController();
  var vinNumberCtr = TextEditingController();

  SearchCarProvider(super.state);

  void resetFormControllers() {
    plateDistrictCtr.clear();
    plateYearCtr.clear();
    plateIdentifierCtr.clear();
    vinNumberCtr.clear();
    state.vinNumber = null;
    state.plateNumber = null;
  }

  Future<dynamic> searchCar({
    required String assetCode,
  }) async {
    state = state.copyWith(searchCarState: SendingRequest());
    await Api.doGet(
        endPoint: SCAN_ASSET,
        body: {"asset_code": assetCode},
        token: await AuthProvider.getSavedToken(),
        then: (responseData, err) {
          if (err.isEmpty) {
            state = state.copyWith(searchCarState: RequestSucceed());
          } else {
            state = state.copyWith(searchCarState: RequestFailed(message: err));
            return err;
          }
        });
  }

  void setPlateNumber() {
    state = state.copyWith(
        plateNumber:
            "${plateIdentifierCtr.text}-${plateYearCtr.text}-${plateDistrictCtr.text}");
  }

  void setVinNumber() {
    state = state.copyWith(vinNumber: vinNumberCtr.text);
  }

  void setUsePlate(bool value) {
    state = state.copyWith(usePlate: value);
  }
}

class VerifyCarState {
  VerifyCarState.initial();

  String? plateNumber;
  String? vinNumber;
  RESTState? searchCarState;
  bool usePlate = true;

  VerifyCarState(
      {this.plateNumber,
      this.vinNumber,
      this.searchCarState,
      this.usePlate = true});

  VerifyCarState copyWith(
      {String? plateNumber,
      String? vinNumber,
      RESTState? searchCarState,
      bool? usePlate}) {
    return VerifyCarState(
      plateNumber: plateNumber ?? this.plateNumber,
      vinNumber: vinNumber ?? this.vinNumber,
      searchCarState: searchCarState ?? this.searchCarState,
      usePlate: usePlate ?? this.usePlate,
    );
  }
}
