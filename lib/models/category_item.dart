import 'package:flutter/material.dart';

enum CategoryKind { muncak, camping, paketHemat }

class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.name,
    required this.kind,
    required this.color,
    required this.description,
  });

  final String id;
  final String name;
  final CategoryKind kind;
  final Color color;
  final String description;
}
