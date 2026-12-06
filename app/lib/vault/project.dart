/// A topic: typed view over `projects/<slug>.json` (schemas/project.schema.json).
class Project {
  Project(this.json);

  final Map<String, Object?> json;

  String get id => json['id']! as String;
  String get name => json['name']! as String;
  String get description => json['description'] as String? ?? '';
  bool get archived => json['archived'] == true;

  /// Items of this topic are never sent to AI APIs.
  bool get localOnly => json['localOnly'] == true;
}
