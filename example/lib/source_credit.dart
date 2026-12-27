import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class SourceCredit extends StatelessWidget {
  const SourceCredit({super.key});

  static final Uri _repository = Uri.parse(
    "https://github.com/sharmadhiraj/flutter_secure_token_manager",
  );

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          "Made by Dhiraj Sharma",
          style: Theme.of(context).textTheme.bodySmall,
        ),
        Semantics(
          link: true,
          child: TextButton(
            onPressed: () => launchUrl(_repository),
            child: const Text("Source on GitHub"),
          ),
        ),
      ],
    );
  }
}
