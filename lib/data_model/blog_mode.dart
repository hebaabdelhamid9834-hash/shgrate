class BlogModel {
  int id;
  String title;
  String slug;
  String shortDescription;
  String description;
  String banner;
  String metaTitle;
  String metaDescription;
  int status;
  String category;

  BlogModel({
    required this.id,
    required this.title,
    required this.slug,
    required this.shortDescription,
    required this.description,
    required this.banner,
    required this.metaTitle,
    required this.metaDescription,
    required this.status,
    required this.category,
  });

  factory BlogModel.fromJson(Map<String, dynamic> json) {
    return BlogModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      shortDescription: json['short_description']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      banner: json['banner']?.toString() ?? '',
      metaTitle: json['meta_title']?.toString() ?? '',
      metaDescription: json['meta_description']?.toString() ?? '',
      status: (json['status'] as num?)?.toInt() ?? 0,
      category: json['category']?.toString() ?? '',
    );
  }

  String? get imageUrl => null;
}

class BlogsData {
  bool result;
  List<BlogModel> blogs;
  List<dynamic> selectedCategories;
  dynamic search;
  List<BlogModel> recentBlogs;

  BlogsData({
    required this.result,
    required this.blogs,
    required this.selectedCategories,
    required this.search,
    required this.recentBlogs,
  });

  factory BlogsData.fromJson(Map<String, dynamic> json) {
    final rawBlogs = (json['blogs'] is Map ? json['blogs']['data'] : null) as List?;
    final rawRecent = json['recent_blogs'] as List?;
    return BlogsData(
      result: json['result'] == true,
      blogs: rawBlogs == null
          ? <BlogModel>[]
          : rawBlogs
              .whereType<Map<String, dynamic>>()
              .map(BlogModel.fromJson)
              .toList(),
      selectedCategories: (json['selected_categories'] as List?) ?? const [],
      search: json['search'],
      recentBlogs: rawRecent == null
          ? <BlogModel>[]
          : rawRecent
              .whereType<Map<String, dynamic>>()
              .map(BlogModel.fromJson)
              .toList(),
    );
  }
}
