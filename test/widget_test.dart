import 'package:flutter_test/flutter_test.dart';
import 'package:olip_diary_studio/models/studio_models.dart';

void main() {
  test('OlipTemplatePreset catalog has 22 templates and serializes scenes', () {
    expect(kOlipTemplatePresets.length, greaterThanOrEqualTo(22));
    expect(kOlipTemplateCategories, containsAll(['Semua', 'Korporat', 'Viral', 'Story', 'Tech']));

    final scene = OlipSceneItem(
      id: 's1',
      name: 'Adegan 1',
      sceneType: 'stat_counter',
      title: 'Test KPI',
      subtitle: 'Sub',
      content: '+120% Growth',
    );
    final json = scene.toJson();
    expect(json['sceneType'], 'stat_counter');
    expect(json['durationInSeconds'], 6);

    final cloned = scene.cloneWithId('s2', 'Adegan 2');
    expect(cloned.id, 's2');
    expect(cloned.title, 'Test KPI');
  });
}
