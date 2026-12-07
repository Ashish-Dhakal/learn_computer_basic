// Data models for the course content file. Loaded from JSON by ContentRepository.

/// One piece of content inside a section. Each block has a `type` in the JSON.
sealed class ContentBlock {
  const ContentBlock();

  factory ContentBlock.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String? ?? '';
    switch (type) {
      case 'paragraph':
        return ParagraphBlock(json['text'] as String);
      case 'heading':
        return HeadingBlock(json['text'] as String);
      case 'ul':
        return ListBlock(items: (json['items'] as List).cast<String>(), ordered: false);
      case 'ol':
        return ListBlock(items: (json['items'] as List).cast<String>(), ordered: true);
      case 'list': // older form: "ordered" flag decides the list style
        return ListBlock(
          items: (json['items'] as List).cast<String>(),
          ordered: json['ordered'] as bool? ?? false,
        );
      case 'table':
        return TableBlock(
          columns: (json['columns'] as List).cast<String>(),
          rows: (json['rows'] as List)
              .map((r) => (r as List).cast<String>())
              .toList(),
        );
      case 'code':
        return CodeBlock(
          language: json['language'] as String? ?? 'text',
          code: json['code'] as String,
        );
      case 'note':
        return NoteBlock(
          style: json['style'] as String? ?? 'info',
          text: json['text'] as String,
        );
      case 'image':
        return ImageBlock(
          src: json['src'] as String,
          caption: json['caption'] as String?,
        );
      default:
        return UnknownBlock(type);
    }
  }
}

class ParagraphBlock extends ContentBlock {
  final String text; // supports **bold** and `code`
  const ParagraphBlock(this.text);
}

class HeadingBlock extends ContentBlock {
  final String text;
  const HeadingBlock(this.text);
}

class ListBlock extends ContentBlock {
  final List<String> items;
  final bool ordered;
  const ListBlock({required this.items, required this.ordered});
}

class TableBlock extends ContentBlock {
  final List<String> columns;
  final List<List<String>> rows;
  const TableBlock({required this.columns, required this.rows});
}

class CodeBlock extends ContentBlock {
  final String language;
  final String code;
  const CodeBlock({required this.language, required this.code});
}

class NoteBlock extends ContentBlock {
  final String style; // info | tip | warning
  final String text;
  const NoteBlock({required this.style, required this.text});
}

class ImageBlock extends ContentBlock {
  final String src; // asset path now, URL later
  final String? caption;
  const ImageBlock({required this.src, this.caption});
}

/// A block type this app version does not know. It is skipped when rendering.
class UnknownBlock extends ContentBlock {
  final String type;
  const UnknownBlock(this.type);
}

class Section {
  final String heading;
  final List<ContentBlock> blocks;
  const Section({required this.heading, required this.blocks});

  factory Section.fromJson(Map<String, dynamic> json) {
    final rawBlocks = json['blocks'] as List?;
    final blocks = rawBlocks != null
        ? rawBlocks
            .map((b) => ContentBlock.fromJson(b as Map<String, dynamic>))
            .toList()
        // Older files used a single "body" string; keep them working.
        : [ParagraphBlock(json['body'] as String? ?? '')];
    return Section(heading: json['heading'] as String, blocks: blocks);
  }
}

class Chapter {
  final String id;
  final String title;
  final String summary;
  final String image; // asset path of the chapter illustration
  final List<Section> sections;
  final Quiz quiz;

  /// Title without the "Chapter N:" prefix, e.g. "Computer Hardware".
  String get shortTitle => title.replaceFirst(RegExp(r'^Chapter \d+:\s*'), '');

  const Chapter({
    required this.id,
    required this.title,
    required this.summary,
    required this.image,
    required this.sections,
    required this.quiz,
  });

  factory Chapter.fromJson(Map<String, dynamic> json) => Chapter(
        id: json['id'] as String,
        title: json['title'] as String,
        summary: json['summary'] as String,
        image: json['image'] as String,
        sections: (json['sections'] as List)
            .map((s) => Section.fromJson(s as Map<String, dynamic>))
            .toList(),
        quiz: Quiz.fromJson(json['quiz'] as Map<String, dynamic>),
      );
}

class QuizQuestion {
  final String question;
  final List<String> options;
  final int answer; // index into options
  const QuizQuestion({
    required this.question,
    required this.options,
    required this.answer,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) => QuizQuestion(
        question: json['question'] as String,
        options: (json['options'] as List).cast<String>(),
        answer: json['answer'] as int,
      );
}

class Quiz {
  final String title;
  final List<QuizQuestion> questions;
  const Quiz({required this.title, required this.questions});

  factory Quiz.fromJson(Map<String, dynamic> json) => Quiz(
        title: json['title'] as String,
        questions: (json['questions'] as List)
            .map((q) => QuizQuestion.fromJson(q as Map<String, dynamic>))
            .toList(),
      );
}

class CourseContent {
  final int schemaVersion;
  final List<Chapter> chapters;
  final Quiz finalTest;
  const CourseContent({
    required this.schemaVersion,
    required this.chapters,
    required this.finalTest,
  });

  factory CourseContent.fromJson(Map<String, dynamic> json) => CourseContent(
        schemaVersion: json['schemaVersion'] as int? ?? 1,
        chapters: (json['chapters'] as List)
            .map((c) => Chapter.fromJson(c as Map<String, dynamic>))
            .toList(),
        finalTest: Quiz.fromJson(json['finalTest'] as Map<String, dynamic>),
      );
}
