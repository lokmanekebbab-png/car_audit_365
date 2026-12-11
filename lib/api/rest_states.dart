abstract class RESTState {}

class SendingRequest extends RESTState {}

class RequestSucceed extends RESTState {
  final String message;

  RequestSucceed({this.message = ''});
}

class RequestFailed extends RESTState {
  final String message;

  RequestFailed({
    required this.message,
  });
}
