/// عنوان السورة كما يُعرض: اسمها وحده، بلا كلمة «سورة».
///
/// ملفات المصحف تكتب الاسم وحده («المُلك») وملفات الروايات تكتبه مع الكلمة
/// («سورة الملك»)، فالتوحيد في مكان واحد: تُطرح الكلمة إن وُجدت، ولا تُضاف.
String surahTitle(String name) {
  var bare = name.trim();
  while (bare.startsWith('سورة')) {
    bare = bare.substring('سورة'.length).trim();
  }
  return bare;
}
