import "package:efa_error/efa_error.dart";
import "package:efa_platform_client/efa_platform_client.dart";
import "package:eve_fit_assistant/pages/setting/account/errors.dart";
import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";

import "../../../test_helpers.dart";

void main() {
  testWidgets("registered inline account errors include errno", (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (buildContext) {
            context = buildContext;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final message = accountErrorMessage(
      context,
      AccountApiException(
        401,
        "invalid_credentials",
        "legacy diagnostic",
        null,
        Errors.platformAccountInvalidCredentials(),
      ),
    );

    expect(message, "[E30001] 邮箱地址或密码不正确。请检查登录信息后重试。");
  });

  testWidgets("legacy-only account errors use the generic registered fallback", (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (buildContext) {
            context = buildContext;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    final message = accountErrorMessage(
      context,
      const AccountApiException(401, "invalid_credentials", "legacy diagnostic"),
    );

    expect(message, "[E1000] 操作未能完成。请重试，或查看错误详情。");
  });
}
