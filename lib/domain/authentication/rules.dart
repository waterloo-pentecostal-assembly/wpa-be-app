const kEmailRegex =
    r"""^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)*\.[a-zA-Z]{2,}$""";

/// Length of an emailed sign-in code.
const kSignInCodeLength = 6;

/// How long before another code can be requested.
const kResendCodeDelay = Duration(seconds: 60);
