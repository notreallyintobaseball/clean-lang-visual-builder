import 'package:yaml/yaml.dart';

class Behavior {
  const Behavior(this.name, this.description);
  final String name;
  final String description;
}

class Attribute {
  const Attribute(this.name, this.type);
  final String name;
  final String type;
}

enum NodeKind { valueObject, entity }

class DomainNode {
  const DomainNode({
    required this.name,
    required this.kind,
    this.attributes = const [],
    this.behaviors = const [],
  });

  final String name;
  final NodeKind kind;
  final List<Attribute> attributes;
  final List<Behavior> behaviors;
}

class DomainModel {
  const DomainModel(this.nodes);
  final List<DomainNode> nodes;

  DomainNode? byName(String name) {
    for (final n in nodes) {
      if (n.name == name) return n;
    }
    return null;
  }
}

class DomainParseException implements Exception {
  DomainParseException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Parses the domain YAML into a [DomainModel].
/// Throws [DomainParseException] when the text is invalid.
DomainModel parseDomain(String source) {
  final Object? root;
  try {
    root = loadYaml(source);
  } on YamlException catch (e) {
    throw DomainParseException(e.message);
  }
  if (root == null) return const DomainModel([]);
  if (root is! Map) {
    throw DomainParseException('Top level must be a mapping with "domain".');
  }
  final domain = root['domain'];
  if (domain == null) return const DomainModel([]);
  if (domain is! Map) {
    throw DomainParseException('"domain" must be a mapping.');
  }

  final nodes = <DomainNode>[];
  _readSection(domain['value_objects'], NodeKind.valueObject, nodes);
  _readSection(domain['entities'], NodeKind.entity, nodes);
  return DomainModel(nodes);
}

void _readSection(Object? section, NodeKind kind, List<DomainNode> out) {
  if (section == null) return;
  if (section is! Map) {
    throw DomainParseException(
        '"${kind == NodeKind.valueObject ? 'value_objects' : 'entities'}" must be a mapping.');
  }
  section.forEach((name, body) {
    final map = body is Map ? body : const {};
    out.add(DomainNode(
      name: '$name',
      kind: kind,
      attributes: _readAttributes(map['attributes']),
      behaviors: _readBehaviors(map['behaviors']),
    ));
  });
}

List<Attribute> _readAttributes(Object? raw) {
  final result = <Attribute>[];
  void add(Object? name, Object? type) =>
      result.add(Attribute('$name', type == null ? '' : '$type'));

  if (raw is List) {
    for (final item in raw) {
      if (item is Map) {
        item.forEach(add);
      } else if (item != null) {
        add(item, null);
      }
    }
  } else if (raw is Map) {
    raw.forEach(add);
  }
  return result;
}

List<Behavior> _readBehaviors(Object? raw) {
  final result = <Behavior>[];
  String clean(Object? v) =>
      v == null ? '' : '$v'.replaceAll(RegExp(r'\s+'), ' ').trim();

  if (raw is Map) {
    raw.forEach((k, v) => result.add(Behavior('$k', clean(v))));
  } else if (raw is List) {
    for (final item in raw) {
      if (item is Map) {
        item.forEach((k, v) => result.add(Behavior('$k', clean(v))));
      } else if (item != null) {
        result.add(Behavior(clean(item), ''));
      }
    }
  }
  return result;
}
