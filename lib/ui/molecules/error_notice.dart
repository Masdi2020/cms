import 'package:flutter/material.dart';

import '../../utils/error_message.dart';

void notifyError(BuildContext context, Object e) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(errorMessage(e))));
