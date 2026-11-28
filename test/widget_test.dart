import 'package:flutter_test/flutter_test.dart';
import 'package:olip_diary_studio/models/studio_models.dart';

void main() {
  test('OlipTemplatePreset catalog has presets and serializes scenes', () {
    expect(kOlipTemplatePresets.length, greaterThanOrEqualTo(10));
    final scene = OlipSceneItem(
      id: 's1',
      name: 'Adegan 1',
      sceneType: 'quote_minimal',
      title: 'Test',
      subtitle: 'Sub',
      content: 'Hello Cloud Run',
    );
    final json = scene.toJson();
    expect(json['sceneType'], 'quote_minimal');
    expect(json['durationInSeconds'], 6);
  });
}
