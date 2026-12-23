import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:dexor/features/developer_tools/csv_json/csv_json_screen.dart';
import 'package:dexor/features/developer_tools/json_to_models/model_generator.dart';
import 'package:dexor/features/developer_tools/xml_formatter/xml_formatter_screen.dart';
import 'package:dexor/features/encoding_tools/number_base/number_base_converter_screen.dart';
import 'package:dexor/features/image/core/tools/image_collage.dart';
import 'package:dexor/features/image/core/tools/image_privacy.dart';
import 'package:dexor/features/image/core/tools/color_vision_simulator.dart';
import 'package:dexor/features/security/file_checksum/file_checksum_screen.dart';
import 'package:dexor/features/text_data/markdown_html/markdown_html_screen.dart';
import 'package:dexor/features/developer_tools/sql_formatter/sql_formatter_screen.dart';
import 'package:dexor/features/developer_tools/xml_json/xml_json_screen.dart';
import 'package:dexor/features/encoding_tools/base32/base32_screen.dart';
import 'package:dexor/features/text_data/text_replace/text_replace_screen.dart';
import 'package:dexor/features/image/core/tools/image_watermark.dart';
import 'package:dexor/features/security/totp/totp_screen.dart';
import 'package:dexor/features/developer_tools/toml_json/toml_json_screen.dart';
import 'package:dexor/features/developer_tools/css_formatter/css_formatter_screen.dart';
import 'package:dexor/features/image/core/tools/image_compare.dart';
import 'package:dexor/features/image/core/tools/barcode_generator.dart';
import 'package:dexor/features/encoding_tools/cipher/cipher_screen.dart';
import 'package:dexor/features/text_data/data_extractor/data_extractor_screen.dart';
import 'package:dexor/features/image/core/tools/image_frame.dart';
import 'package:dexor/features/developer_tools/html_formatter/html_formatter_screen.dart';
import 'package:dexor/features/developer_tools/jsonpath/jsonpath_screen.dart';
import 'package:dexor/features/developer_tools/json_schema/json_schema_screen.dart';
import 'package:dexor/features/encoding_tools/base58/base58_screen.dart';
import 'package:dexor/features/text_data/markdown_table/markdown_table_screen.dart';
import 'package:dexor/features/image/core/tools/image_ascii.dart';
import 'package:dexor/features/datetime/date_calculator/date_calculator_screen.dart';
import 'package:dexor/features/developer_tools/json_diff/json_diff_screen.dart';
import 'package:dexor/features/developer_tools/jwt_builder/jwt_builder_screen.dart';
import 'package:dexor/features/image/core/tools/image_placeholder.dart';
import 'package:dexor/features/text_data/markdown_toc/markdown_toc_screen.dart';
import 'package:dexor/features/text_data/word_frequency/word_frequency_screen.dart';
import 'package:dexor/features/developer_tools/url_codec/url_codec_screen.dart';
import 'package:dexor/features/developer_tools/subnet_calculator/subnet_calculator_screen.dart';
import 'package:dexor/features/text_data/html_to_markdown/html_to_markdown_screen.dart';
import 'package:dexor/features/image/core/tools/image_palette.dart';
import 'package:dexor/features/developer_tools/json_lines/json_lines_screen.dart';
import 'package:dexor/features/developer_tools/string_escaper/string_escaper_screen.dart';
import 'package:dexor/features/image/core/tools/image_stitcher.dart';
import 'package:dexor/features/security/passphrase/passphrase_screen.dart';
import 'package:dexor/features/developer_tools/json_schema_generator/json_schema_generator_screen.dart';
import 'package:dexor/features/encoding_tools/punycode/punycode_screen.dart';
import 'package:dexor/features/text_data/slug_generator/slug_generator_screen.dart';
import 'package:dexor/features/security/ssh_key_inspector/ssh_key_inspector_screen.dart';
import 'package:dexor/features/developer_tools/csv_sql/csv_sql_screen.dart';
import 'package:dexor/features/text_data/markdown_lint/markdown_lint_screen.dart';
import 'package:dexor/features/encoding_tools/quoted_printable/quoted_printable_screen.dart';
import 'package:dexor/features/colors/color_name/color_name_screen.dart';
import 'package:dexor/features/converters/unit_converter/unit_converter_screen.dart';
import 'package:dexor/features/converters/roman_numerals/roman_numerals_screen.dart';
import 'package:dexor/features/text_data/text_chunker/text_chunker_screen.dart';
import 'package:dexor/features/developer_tools/mime_types/mime_types_screen.dart';
import 'package:dexor/features/converters/number_words/number_words_screen.dart';
import 'package:dexor/features/datetime/age_calculator/age_calculator_screen.dart';
import 'package:dexor/features/encoding_tools/base62/base62_screen.dart';
import 'package:dexor/features/developer_tools/ulid/ulid_screen.dart';
import 'package:dexor/features/image/core/tools/image_levels.dart';
import 'package:dexor/features/text_data/markdown_table_csv/markdown_table_csv_screen.dart';
import 'package:dexor/features/encoding_tools/data_uri/data_uri_screen.dart';
import 'package:dexor/features/developer_tools/semver/semver_screen.dart';
import 'package:dexor/features/developer_tools/curl_converter/curl_converter_screen.dart';
import 'package:dexor/features/image/core/tools/image_sharpen.dart';
import 'package:dexor/features/datetime/week_number/week_number_screen.dart';
import 'package:dexor/features/encoding_tools/vigenere/vigenere_screen.dart';
import 'package:dexor/features/encoding_tools/base85/base85_screen.dart';
import 'package:dexor/features/developer_tools/http_status/http_status_screen.dart';
import 'package:dexor/features/datetime/cron_builder/cron_builder_screen.dart';
import 'package:dexor/features/image/core/tools/image_histogram.dart';
import 'package:dexor/features/image/core/tools/favicon_generator.dart';
import 'package:dexor/features/image/core/tools/image_effects.dart';
import 'package:dexor/features/text_data/line_sorter/line_sorter_screen.dart';
import 'package:dexor/features/audio/core/tools/mp3_tools.dart';
import 'package:dexor/features/audio/core/tools/mp3_id3_tools.dart';
import 'package:dexor/features/audio/core/tools/wav_tools.dart';
import 'package:dexor/features/image/core/tools/image_color_tint.dart';
import 'package:dexor/features/security/password_policy/password_policy_screen.dart';
import 'package:dexor/features/developer_tools/ascii_table/ascii_table_screen.dart';
import 'package:dexor/features/converters/temperature/temperature_screen.dart';
import 'package:dexor/features/developer_tools/text_shadow/text_shadow_screen.dart';
import 'package:dexor/features/text_data/subtitle_shifter/subtitle_shifter_screen.dart';
import 'package:dexor/features/encoding_tools/ieee754/ieee754_screen.dart';
import 'package:dexor/features/colors/oklch/oklch_screen.dart';
import 'package:dexor/features/converters/angle/angle_screen.dart';
import 'package:dexor/features/image/core/tools/image_histogram_equalizer.dart';
import 'package:dexor/features/developer_tools/flexbox/flexbox_screen.dart';
import 'package:dexor/features/security/url_safety/url_safety_screen.dart';
import 'package:dexor/features/datetime/zodiac/zodiac_screen.dart';
import 'package:dexor/features/image/core/tools/image_channel_extractor.dart';
import 'package:dexor/features/developer_tools/htaccess_redirect/htaccess_redirect_screen.dart';
import 'package:dexor/features/encoding_tools/tap_code/tap_code_screen.dart';
import 'package:dexor/features/converters/energy/energy_screen.dart';
import 'package:dexor/features/security/secret_scanner/secret_scanner_screen.dart';
import 'package:dexor/features/text_data/markdown_links/markdown_links_screen.dart';
import 'package:dexor/features/encoding_tools/crockford_base32/crockford_base32_screen.dart';
import 'package:dexor/features/developer_tools/editorconfig/editorconfig_screen.dart';
import 'package:dexor/features/datetime/sunrise_sunset/sunrise_sunset_screen.dart';
import 'package:dexor/features/colors/color_shades/color_shades_screen.dart';
import 'package:dexor/features/security/csp_header/csp_header_screen.dart';
import 'package:dexor/features/developer_tools/conventional_commit/conventional_commit_screen.dart';
import 'package:dexor/features/converters/pressure/pressure_screen.dart';
import 'package:dexor/features/developer_tools/box_shadow/box_shadow_screen.dart';
import 'package:dexor/features/text_data/text_summarizer/text_summarizer_screen.dart';
import 'package:dexor/features/image/core/tools/image_color_balance.dart';
import 'package:dexor/features/converters/speed/speed_screen.dart';
import 'package:dexor/features/developer_tools/html_jsx/html_jsx_screen.dart';
import 'package:dexor/features/text_data/subtitle_converter/subtitle_converter_screen.dart';
import 'package:dexor/features/image/core/tools/image_invert.dart';
import 'package:dexor/features/converters/data_size/data_size_screen.dart';
import 'package:dexor/features/security/basic_auth/basic_auth_screen.dart';
import 'package:dexor/features/image/core/tools/image_halftone.dart';
import 'package:dexor/features/converters/data_rate/data_rate_screen.dart';
import 'package:dexor/features/text_data/markdown_plain/markdown_plain_screen.dart';
import 'package:dexor/features/developer_tools/robots_generator/robots_generator_screen.dart';
import 'package:dexor/features/datetime/meeting_planner/meeting_planner_screen.dart';
import 'package:dexor/features/image/core/tools/image_channel_mixer.dart';
import 'package:dexor/features/text_data/csv_join/csv_join_screen.dart';
import 'package:dexor/features/datetime/timezone/timezone_screen.dart'
    show timezoneOffsetFor, timezoneOffsetLabel, timezoneZoneNames;
import 'package:dexor/features/developer_tools/json_pointer/json_pointer_screen.dart';
import 'package:dexor/features/encoding_tools/a1z26/a1z26_screen.dart';
import 'package:dexor/features/image/core/tools/image_color_replacer.dart';
import 'package:dexor/features/converters/torque/torque_screen.dart';
import 'package:dexor/features/developer_tools/glob_tester/glob_tester_screen.dart';
import 'package:dexor/features/image/core/tools/image_swirl.dart';
import 'package:dexor/features/converters/power/power_screen.dart';
import 'package:dexor/features/security/random_bytes/random_bytes_screen.dart';
import 'package:dexor/features/encoding_tools/braille/braille_screen.dart';
import 'package:dexor/features/image/core/tools/image_oil_paint.dart';
import 'package:dexor/features/developer_tools/meta_tags/meta_tags_screen.dart';
import 'package:dexor/features/text_data/csv_merger/csv_merger_screen.dart';
import 'package:dexor/features/converters/frequency/frequency_screen.dart';
import 'package:dexor/features/encoding_tools/polybius/polybius_screen.dart';
import 'package:dexor/features/image/core/tools/image_chromatic_aberration.dart';
import 'package:dexor/features/developer_tools/shell_quote/shell_quote_screen.dart';
import 'package:dexor/features/security/shamir_secret_sharing/shamir_secret_sharing_screen.dart';
import 'package:dexor/features/encoding_tools/gray_code/gray_code_screen.dart';
import 'package:dexor/features/image/core/tools/image_bloom.dart';
import 'package:dexor/features/developer_tools/query_string_json/query_string_json_screen.dart';
import 'package:dexor/features/text_data/text_cleaner/text_cleaner_screen.dart';
import 'package:dexor/features/colors/apca_contrast/apca_contrast_screen.dart';
import 'package:dexor/features/datetime/julian_date/julian_date_screen.dart';
import 'package:dexor/features/image/core/tools/image_noise.dart';
import 'package:dexor/features/converters/fuel_economy/fuel_economy_screen.dart';
import 'package:dexor/features/encoding_tools/bacon_cipher/bacon_cipher_screen.dart';
import 'package:dexor/features/image/core/tools/image_dither.dart';
import 'package:dexor/features/text_data/text_wrapper/text_wrapper_screen.dart';
import 'package:dexor/features/datetime/sleep_cycle/sleep_cycle_screen.dart';
import 'package:dexor/features/converters/cooking_converter/cooking_converter_screen.dart';
import 'package:dexor/features/image/core/tools/image_emboss.dart';
import 'package:dexor/features/developer_tools/line_endings/line_endings_screen.dart';
import 'package:dexor/features/encoding_tools/base45/base45_screen.dart';
import 'package:dexor/features/developer_tools/env_json/env_json_screen.dart';
import 'package:dexor/features/developer_tools/sql_insert_extractor/sql_insert_extractor_screen.dart';
import 'package:dexor/features/text_data/readability/readability_screen.dart';
import 'package:dexor/features/colors/color_converter/color_converter_screen.dart';
import 'package:dexor/features/encoding_tools/base91/base91_screen.dart';
import 'package:dexor/features/developer_tools/nanoid/nanoid_screen.dart';
import 'package:dexor/features/developer_tools/http_header_parser/http_header_parser_screen.dart';
import 'package:dexor/features/datetime/date_formatter/date_formatter_screen.dart';
import 'package:dexor/features/developer_tools/yaml_formatter/yaml_formatter_screen.dart';
import 'package:dexor/features/developer_tools/ipv6_subnet/ipv6_subnet_screen.dart';
import 'package:dexor/features/text_data/html_table/html_table_screen.dart';
import 'package:dexor/features/text_data/nato_phonetic/nato_phonetic_screen.dart';
import 'package:dexor/features/developer_tools/graphql_formatter/graphql_formatter_screen.dart';
import 'package:dexor/features/developer_tools/user_agent_parser/user_agent_parser_screen.dart';
import 'package:dexor/features/converters/scientific_notation/scientific_notation_screen.dart';
import 'package:dexor/features/image/image_base64/image_base64_screen.dart';
import 'package:dexor/features/developer_tools/chmod_calculator/chmod_calculator_screen.dart';
import 'package:dexor/features/text_data/csv_profiler/csv_profiler_screen.dart';
import 'package:dexor/features/datetime/business_days/business_days_screen.dart';
import 'package:dexor/features/audio/wav_info/wav_info_screen.dart';
import 'package:dexor/features/security/pkce_generator/pkce_generator_screen.dart';
import 'package:dexor/features/converters/css_units/css_unit_converter_screen.dart';
import 'package:dexor/features/text_data/bionic_reading/bionic_reading_screen.dart';
import 'package:dexor/features/image/base64_to_image/base64_to_image_screen.dart';
import 'package:dexor/features/developer_tools/gitignore_generator/gitignore_generator_screen.dart';
import 'package:dexor/features/converters/aspect_ratio/aspect_ratio_screen.dart';
import 'package:dexor/features/colors/color_mixer/color_mixer_screen.dart';
import 'package:dexor/features/encoding_tools/rail_fence/rail_fence_screen.dart';
import 'package:dexor/features/developer_tools/plist_json/plist_json_screen.dart';
import 'package:dexor/features/converters/download_time/download_time_screen.dart';
import 'package:dexor/features/image/core/tools/image_metadata.dart';
import 'package:dexor/features/image/exif_viewer/exif_viewer_screen.dart'
    show parseImageMetadata;
import 'package:dexor/features/text_data/csv_deduplicator/csv_deduplicator_screen.dart';
import 'package:dexor/features/text_data/text_redactor/text_redactor_screen.dart';
import 'package:dexor/features/colors/color_temperature/color_temperature_screen.dart';
import 'package:dexor/features/developer_tools/ini_json/ini_json_screen.dart';
import 'package:dexor/features/image/core/tools/image_duotone.dart';
import 'package:dexor/features/image/core/tools/image_meme.dart';
import 'package:dexor/features/security/pbkdf2/pbkdf2_screen.dart';
import 'package:dexor/features/text_data/fake_data/fake_data_screen.dart';
import 'package:dexor/features/datetime/work_hours/work_hours_screen.dart';
import 'package:dexor/features/developer_tools/json5_converter/json5_converter_screen.dart';
import 'package:dexor/features/text_data/csv_filter_sort/csv_filter_sort_screen.dart';
import 'package:dexor/features/colors/color_difference/color_difference_screen.dart';
import 'package:dexor/features/image/core/tools/image_vignette.dart';
import 'package:dexor/features/developer_tools/crc32/crc32_screen.dart';
import 'package:dexor/features/text_data/csv_group_aggregate/csv_group_aggregate_screen.dart';
import 'package:dexor/features/encoding_tools/playfair/playfair_screen.dart';
import 'package:dexor/features/image/core/tools/image_posterize.dart';
import 'package:dexor/features/developer_tools/json_flatten/json_flatten_screen.dart';
import 'package:dexor/features/security/hotp/hotp_screen.dart';
import 'package:dexor/features/datetime/moon_phase/moon_phase_screen.dart';
import 'package:dexor/features/image/core/tools/image_edge_detector.dart';
import 'package:dexor/features/developer_tools/json_merge/json_merge_screen.dart';
import 'package:dexor/features/text_data/markdown_table_formatter/markdown_table_formatter_screen.dart';
import 'package:dexor/features/image/core/tools/image_hue_shift.dart';
import 'package:dexor/features/converters/ppi_calculator/ppi_calculator_screen.dart';
import 'package:dexor/features/text_data/csv_transpose/csv_transpose_screen.dart';
import 'package:dexor/features/image/core/tools/image_threshold.dart';
import 'package:dexor/features/security/hmac/hmac_screen.dart';
import 'package:dexor/features/developer_tools/json_patch/json_patch_screen.dart';
import 'package:dexor/features/developer_tools/css_grid/css_grid_screen.dart';
import 'package:dexor/features/text_data/text_reverser/text_reverser_screen.dart';
import 'package:dexor/features/image/core/tools/image_curves.dart';
import 'package:dexor/features/converters/paper_size/paper_size_screen.dart';
import 'package:dexor/features/developer_tools/css_filter/css_filter_screen.dart';
import 'package:dexor/features/security/sri_hash/sri_hash_screen.dart';
import 'package:dexor/features/image/core/tools/image_median_filter.dart';
import 'package:dexor/features/converters/time/time_screen.dart';
import 'package:dexor/features/developer_tools/sitemap/sitemap_generator_screen.dart';
import 'package:dexor/features/encoding_tools/base36/base36_screen.dart';
import 'package:dexor/features/image/core/tools/image_gaussian_blur.dart';
import 'package:dexor/features/security/recovery_codes/recovery_codes_screen.dart';
import 'package:dexor/features/developer_tools/css_keyframes/css_keyframes_screen.dart';
import 'package:dexor/features/text_data/smart_quotes/smart_quotes_screen.dart';
import 'package:dexor/features/image/core/tools/image_solarize.dart';
import 'package:dexor/features/converters/flow_rate/flow_rate_screen.dart';
import 'package:dexor/features/security/security_headers/security_headers_screen.dart';
import 'package:dexor/features/text_data/text_repeater/text_repeater_screen.dart';
import 'package:dexor/features/image/core/tools/image_color_quantizer.dart';
import 'package:dexor/features/converters/density/density_screen.dart';
import 'package:dexor/features/developer_tools/docker_run/docker_run_screen.dart';
import 'package:dexor/features/datetime/countdown/countdown_screen.dart';
import 'package:dexor/features/security/cors_headers/cors_headers_screen.dart';
import 'package:dexor/features/image/core/tools/image_channel_swap.dart';
import 'package:dexor/features/text_data/random_picker/random_picker_screen.dart';
import 'package:dexor/features/developer_tools/nginx_config/nginx_config_screen.dart';
import 'package:dexor/features/text_data/text_align/text_align_screen.dart';
import 'package:dexor/features/image/core/tools/image_circle_crop.dart';
import 'package:dexor/features/datetime/calendar/calendar_screen.dart';
import 'package:dexor/features/developer_tools/gitattributes/gitattributes_screen.dart';
import 'package:dexor/features/text_data/text_line_numberer/text_line_numberer_screen.dart';
import 'package:dexor/features/image/core/tools/image_reflection.dart';
import 'package:dexor/features/converters/iso_duration/iso_duration_screen.dart';
import 'package:dexor/features/developer_tools/systemd_service/systemd_service_screen.dart';
import 'package:dexor/features/text_data/unicode_text_styler/unicode_text_styler_screen.dart';
import 'package:dexor/features/image/core/tools/image_drop_shadow.dart';
import 'package:dexor/features/security/openssl_command/openssl_command_screen.dart';
import 'package:dexor/features/developer_tools/ssh_config/ssh_config_screen.dart';
import 'package:dexor/features/text_data/text_truncator/text_truncator_screen.dart';
import 'package:dexor/features/image/core/tools/image_color_splash.dart';
import 'package:dexor/features/datetime/recurring_dates/recurring_date_screen.dart';
import 'package:dexor/features/developer_tools/dockerignore/dockerignore_screen.dart';
import 'package:dexor/features/text_data/number_extractor/number_extractor_screen.dart';
import 'package:dexor/features/image/core/tools/image_motion_blur.dart';
import 'package:dexor/features/security/security_txt/security_txt_screen.dart';
import 'package:dexor/features/developer_tools/dockerfile/dockerfile_screen.dart';
import 'package:dexor/features/text_data/text_similarity/text_similarity_screen.dart';
import 'package:dexor/features/image/core/tools/image_chroma_key.dart';
import 'package:dexor/features/developer_tools/github_badge/github_badge_screen.dart';
import 'package:dexor/features/developer_tools/docker_compose/docker_compose_screen.dart';
import 'package:dexor/features/text_data/character_frequency/character_frequency_screen.dart';
import 'package:dexor/features/image/core/tools/image_spotlight_blur.dart';
import 'package:dexor/features/datetime/timecode/timecode_screen.dart';
import 'package:dexor/features/developer_tools/makefile_generator/makefile_generator_screen.dart';
import 'package:dexor/features/text_data/whitespace_visualizer/whitespace_visualizer_screen.dart';
import 'package:dexor/features/image/core/tools/image_aspect_pad.dart';
import 'package:dexor/features/encoding_tools/xor_cipher/xor_cipher_screen.dart';
import 'package:dexor/features/developer_tools/git_config/git_config_screen.dart';
import 'package:dexor/features/text_data/markdown_escaper/markdown_escaper_screen.dart';
import 'package:dexor/features/image/core/tools/image_pixel_sort.dart';
import 'package:dexor/features/converters/fraction_converter/fraction_converter_screen.dart';
import 'package:dexor/features/developer_tools/db_connection_uri/db_connection_uri_screen.dart';
import 'package:dexor/features/text_data/line_range_extractor/line_range_extractor_screen.dart';
import 'package:dexor/features/image/core/tools/image_tilt_shift.dart';
import 'package:dexor/features/converters/percentage_calculator/percentage_calculator_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  group('CSV ↔ JSON', () {
    test('parses quoted CSV cells, custom delimiters, and types', () {
      const csv =
          'name;role;score;active;note\n'
          '"Ada";"Engineer";42;true;"likes, code"\n'
          'Grace;Admiral;99.5;false;"line ""quoted"""\n';
      final jsonText = csvToJsonText(csv, delimiter: ';');
      final decoded = jsonDecode(jsonText) as List;
      expect(decoded.length, 2);
      expect(decoded[0]['name'], 'Ada');
      expect(decoded[0]['score'], 42);
      expect(decoded[0]['active'], true);
      expect(decoded[0]['note'], 'likes, code');
      expect(decoded[1]['score'], 99.5);
      expect(decoded[1]['note'], 'line "quoted"');

      final stringsOnly = csvToJsonText(
        csv,
        delimiter: ';',
        detectTypes: false,
      );
      final stringRows = jsonDecode(stringsOnly) as List;
      expect(stringRows[0]['score'], '42');
      expect(stringRows[0]['active'], 'true');

      final noHeader = csvToJsonText('a,1\nb,2', hasHeader: false);
      final noHeaderRows = jsonDecode(noHeader) as List;
      expect(noHeaderRows.first.keys, ['column_1', 'column_2']);
      expect(noHeaderRows.first['column_2'], 1);
    });

    test('handles multiline quoted fields and duplicate headers', () {
      const csv = 'id,text,text\n1,"hello\nworld",extra\n';
      final rows = parseCsvRows(csv);
      expect(rows[1][1], 'hello\nworld');
      final decoded = jsonDecode(csvToJsonText(csv)) as List;
      expect(decoded.single['text'], 'hello\nworld');
      expect(decoded.single['text_2'], 'extra');
    });

    test('converts JSON arrays and objects to CSV', () {
      const json = '''
[
  {"name": "Ada", "role": "Engineer", "tags": ["a", "b"]},
  {"name": "Grace", "role": "Admiral, Retired", "note": "line\\nbreak"}
]
''';
      final csv = jsonToCsvText(json);
      expect(csv, contains('name,role,tags,note'));
      expect(csv, contains('Ada,Engineer,"[""a"",""b""]",'));
      expect(csv, contains('"Admiral, Retired"'));
      expect(csv, contains('"line\nbreak"'));

      final noHeader = jsonToCsvText(
        json,
        includeHeader: false,
        delimiter: ';',
      );
      expect(noHeader, isNot(startsWith('name;')));
      expect(noHeader, contains('Ada;Engineer'));

      final single = jsonToCsvText('{"a": 1, "b": true}');
      expect(single, 'a,b\n1,true');

      final primitives = jsonToCsvText('[1,2,3]');
      expect(primitives, 'value\n1\n2\n3');

      expect(() => jsonToCsvText('"scalar"'), throwsFormatException);
      expect(() => jsonToCsvText('bad json'), throwsFormatException);
    });
  });

  group('Line sorter', () {
    test('sorts, deduplicates, trims, filters, and handles numbers', () {
      const input = '  b  \nA\na\n10\n2\n\napple\n';
      final result = transformLines(
        input,
        mode: LineSortMode.ascending,
        dedupe: true,
        removeEmpty: true,
        trim: true,
        numericAware: true,
      );
      expect(result, '2\n10\nA\napple\nb');
    });

    test(
      'supports case sensitivity, descending, lengths, reverse, numbering',
      () {
        expect(
          transformLines(
            'a\nA\nb',
            mode: LineSortMode.ascending,
            caseSensitive: true,
            dedupe: true,
          ),
          'A\na\nb',
        );
        expect(
          transformLines(
            'b\na\nc',
            mode: LineSortMode.ascending,
            reverse: true,
          ),
          'c\nb\na',
        );
        expect(
          transformLines('bbb\na\ncc', mode: LineSortMode.lengthAscending),
          'a\ncc\nbbb',
        );
        expect(
          transformLines('bbb\na\ncc', mode: LineSortMode.lengthDescending),
          'bbb\ncc\na',
        );
        expect(
          transformLines('a\nb', reverse: true, numberLines: true),
          '1. b\n2. a',
        );
        expect(transformLines(''), '');
      },
    );
  });

  group('JSON to Models', () {
    const sample = '''
{
  "id": 1,
  "name": "Ada",
  "active": true,
  "rating": 4.5,
  "tags": ["a", "b"],
  "address": {"city": "London", "zip": "E1"},
  "orders": [
    {"orderId": 10, "total": 9.5},
    {"orderId": 11, "total": 3.0, "coupon": null}
  ],
  "metadata": {}
}
''';

    test('generates nested TypeScript interfaces', () {
      final ts = generateModelsFromJson(
        sample,
        target: ModelTarget.typescript,
        rootName: 'user profile',
      );
      expect(ts, contains('export interface UserProfile {'));
      expect(ts, contains('  id: number;'));
      expect(ts, contains('  name: string;'));
      expect(ts, contains('  active: boolean;'));
      expect(ts, contains('  tags: string[];'));
      expect(ts, contains('  address: UserProfileAddress;'));
      expect(ts, contains('  orders: UserProfileOrder[];'));
      expect(ts, contains('export interface UserProfileAddress {'));
      expect(ts, contains('  city: string;'));
      expect(ts, contains('export interface UserProfileOrder {'));
      expect(ts, contains('  orderId: number;'));
      expect(ts, contains('  coupon: unknown | null;'));
      expect(ts, contains('export interface UserProfileMetadata {'));
    });

    test('generates Dart classes with fromJson and toJson', () {
      final dart = generateModelsFromJson(
        sample,
        target: ModelTarget.dart,
        rootName: 'User',
      );
      expect(dart, contains('class User {'));
      expect(dart, contains('final int id;'));
      expect(dart, contains('final double rating;'));
      expect(dart, contains('final List<String> tags;'));
      expect(dart, contains('final UserAddress address;'));
      expect(dart, contains('final List<UserOrder> orders;'));
      expect(dart, contains('final dynamic coupon;'));
      expect(dart, contains('id: (json["id"] as num).toInt(),'));
      expect(
        dart,
        contains(
          'address: UserAddress.fromJson(json["address"] as Map<String, dynamic>),',
        ),
      );
      expect(
        dart,
        contains(
          'orders: (json["orders"] as List<dynamic>).map((e) => UserOrder.fromJson(e as Map<String, dynamic>)).toList(),',
        ),
      );
      expect(
        dart,
        contains('"orders": orders.map((e) => e.toJson()).toList(),'),
      );
      expect(dart, contains('class UserOrder {'));
      expect(dart, contains('class UserMetadata {'));
    });

    test('supports root arrays and rejects invalid roots', () {
      final ts = generateModelsFromJson(
        '[{"id": 1}, {"id": 2, "name": "x"}]',
        target: ModelTarget.typescript,
        rootName: 'Item',
      );
      expect(ts, contains('export interface Item {'));
      expect(ts, contains('  id: number;'));
      expect(ts, contains('  name: string;'));

      expect(() => generateModelsFromJson('42'), throwsFormatException);
      expect(() => generateModelsFromJson('[]'), throwsFormatException);
      expect(() => generateModelsFromJson('{"a": }'), throwsFormatException);
      expect(generateModelsFromJson('   '), '');
    });

    test('sanitizes invalid identifiers and Dart keywords', () {
      final dart = generateModelsFromJson(
        '{"class": "x", "first-name": "Ada", "2nd": 5}',
        target: ModelTarget.dart,
        rootName: '123 root',
      );
      expect(dart, contains('class Model123Root {'));
      expect(dart, contains('final String classValue;'));
      expect(dart, contains('final String firstName;'));
      expect(dart, contains('final int field2nd;'));
      final ts = generateModelsFromJson(
        '{"first-name": "Ada"}',
        target: ModelTarget.typescript,
      );
      expect(ts, contains('  "first-name": string;'));
    });
  });

  group('Image effects', () {
    img.Image sourceImage() {
      final image = img.Image(width: 2, height: 1);
      image.setPixelRgb(0, 0, 200, 100, 50);
      image.setPixelRgb(1, 0, 0, 0, 0);
      return image;
    }

    test('applies grayscale, invert, brightness, and saturation', () {
      final gray = ImageEffects.apply(
        sourceImage(),
        const ImageEffectConfig(preset: ImageEffectPreset.grayscale),
      );
      final pixel = gray.getPixel(0, 0);
      expect(pixel.r, pixel.g);
      expect(pixel.g, pixel.b);
      expect(pixel.r, closeTo(124, 1));

      final inverted = ImageEffects.apply(
        sourceImage(),
        const ImageEffectConfig(preset: ImageEffectPreset.invert),
      );
      final inv = inverted.getPixel(0, 0);
      expect(inv.r, 55);
      expect(inv.g, 155);
      expect(inv.b, 205);

      final bright = ImageEffects.apply(
        sourceImage(),
        const ImageEffectConfig(brightness: 100),
      );
      expect(bright.getPixel(0, 0).r, 255);

      final desaturated = ImageEffects.apply(
        sourceImage(),
        const ImageEffectConfig(
          saturation: -100,
          preset: ImageEffectPreset.invert,
        ),
      );
      final des = desaturated.getPixel(0, 0);
      expect(des.r, des.g);
      expect(des.g, des.b);
    });

    test('warm and cool presets shift color channels', () {
      final source = img.Image(width: 1, height: 1);
      source.setPixelRgb(0, 0, 120, 120, 120);
      final warm = ImageEffects.apply(
        source,
        const ImageEffectConfig(preset: ImageEffectPreset.warm),
      ).getPixel(0, 0);
      final cool = ImageEffects.apply(
        source,
        const ImageEffectConfig(preset: ImageEffectPreset.cool),
      ).getPixel(0, 0);
      expect(warm.r, greaterThan(warm.b));
      expect(cool.b, greaterThan(cool.r));
    });

    test('processes image bytes and rejects invalid bytes', () {
      final bytes = Uint8List.fromList(img.encodePng(sourceImage()));
      final png = ImageEffects.applyBytes(
        bytes,
        config: const ImageEffectConfig(preset: ImageEffectPreset.sepia),
      );
      final decoded = img.decodePng(png);
      expect(decoded, isNotNull);
      expect(decoded!.width, 2);
      final jpg = ImageEffects.applyBytes(bytes, outputFormat: 'jpg');
      expect(img.decodeJpg(jpg), isNotNull);
      expect(
        () => ImageEffects.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('Favicon generator', () {
    test('creates standard icon sizes, ICO, and web manifest in a ZIP', () {
      final source = img.Image(width: 64, height: 32);
      img.fill(source, color: img.ColorRgb8(20, 120, 220));
      final zipBytes = FaviconGenerator.generateZip(
        Uint8List.fromList(img.encodePng(source)),
        sizes: const [16, 32, 48, 180, 192, 512],
      );
      final archive = ZipDecoder().decodeBytes(zipBytes);
      final names = archive.files.map((file) => file.name).toList();
      expect(
        names,
        containsAll([
          'favicon-16x16.png',
          'favicon-32x32.png',
          'favicon-48x48.png',
          'apple-touch-icon.png',
          'android-chrome-192x192.png',
          'android-chrome-512x512.png',
          'favicon.ico',
          'site.webmanifest',
        ]),
      );
      for (final size in [16, 32, 48, 180, 192, 512]) {
        final name = size == 180
            ? 'apple-touch-icon.png'
            : size == 192
            ? 'android-chrome-192x192.png'
            : size == 512
            ? 'android-chrome-512x512.png'
            : 'favicon-${size}x$size.png';
        final bytes = Uint8List.fromList(
          archive.files.firstWhere((file) => file.name == name).content
              as List<int>,
        );
        final decoded = img.decodePng(bytes);
        expect(decoded, isNotNull);
        expect(decoded!.width, size);
        expect(decoded.height, size);
      }
      final icoBytes = Uint8List.fromList(
        archive.files.firstWhere((file) => file.name == 'favicon.ico').content
            as List<int>,
      );
      expect(icoBytes.sublist(0, 4), [0, 0, 1, 0]);
      final manifest =
          jsonDecode(
                utf8.decode(
                  archive.files
                          .firstWhere((file) => file.name == 'site.webmanifest')
                          .content
                      as List<int>,
                ),
              )
              as Map<String, dynamic>;
      expect((manifest['icons'] as List).length, 6);
    });

    test('can omit ICO and rejects invalid image bytes', () {
      final source = img.Image(width: 16, height: 16);
      img.fill(source, color: img.ColorRgb8(0, 0, 0));
      final archive = ZipDecoder().decodeBytes(
        FaviconGenerator.generateZip(
          Uint8List.fromList(img.encodePng(source)),
          sizes: const [16],
          includeIco: false,
        ),
      );
      final names = archive.files.map((file) => file.name).toList();
      expect(names, contains('favicon-16x16.png'));
      expect(names, isNot(contains('favicon.ico')));
      expect(
        () => FaviconGenerator.generateZip(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('XML formatter', () {
    const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<catalog   version="1" >
  <!-- items -->
  <item id="1"  name="A &amp; B">
    <title>  First  </title>
    <empty />
  </item>
  <item id='2'><title>Second</title></item>
</catalog>''';

    test('formats XML with indentation and normalized tags', () {
      final formatted = formatXml(xml);
      final lines = formatted.split('\n');
      expect(lines, [
        '<?xml version="1.0" encoding="UTF-8"?>',
        '<catalog version="1">',
        '  <!-- items -->',
        '  <item id="1" name="A &amp; B">',
        '    <title>First</title>',
        '    <empty/>',
        '  </item>',
        "  <item id='2'>",
        '    <title>Second</title>',
        '  </item>',
        '</catalog>',
      ]);
      expect(formatXml('   '), '');
      const cdata = '<root><![CDATA[a < b && c > d]]></root>';
      expect(formatXml(cdata), '<root>\n  <![CDATA[a < b && c > d]]>\n</root>');
    });

    test('minifies XML and validates balanced tags', () {
      final minified = minifyXml(xml);
      expect(
        minified,
        '<?xml version="1.0" encoding="UTF-8"?><catalog version="1"><!-- items --><item id="1" name="A &amp; B"><title>First</title><empty/></item><item id=\'2\'><title>Second</title></item></catalog>',
      );
      expect(minifyXml('   '), '');
      expect(() => formatXml('<a><b></a></b>'), throwsFormatException);
      expect(() => formatXml('<a><b></a>'), throwsFormatException);
      expect(() => formatXml('<a>'), throwsFormatException);
      expect(() => formatXml('<!-- open'), throwsFormatException);
      expect(() => formatXml('<>text</>'), throwsFormatException);
      expect(() => minifyXml('<a x="1>'), throwsFormatException);
    });
  });

  group('Number base converter', () {
    test('converts between bases with big integers and prefixes', () {
      expect(convertBase('255', fromBase: 10, toBase: 16), 'FF');
      expect(convertBase('0xFF', fromBase: 16, toBase: 10), '255');
      expect(convertBase('-1010', fromBase: 2, toBase: 10), '-10');
      expect(convertBase('zz', fromBase: 36, toBase: 10), '1295');
      expect(convertBase('10', fromBase: 10, toBase: 2), '1010');
      expect(
        convertBase('FFFFFFFFFFFFFFFFFFFFFFFF', fromBase: 16, toBase: 10),
        '79228162514264337593543950335',
      );
      expect(convertToCommonBases('255', fromBase: 10), {
        2: '11111111',
        8: '377',
        10: '255',
        16: 'FF',
      });
    });

    test('rejects invalid digits, empty input, and invalid bases', () {
      expect(
        () => convertBase('2', fromBase: 2, toBase: 10),
        throwsFormatException,
      );
      expect(
        () => convertBase('', fromBase: 10, toBase: 2),
        throwsFormatException,
      );
      expect(
        () => convertBase('10', fromBase: 1, toBase: 2),
        throwsArgumentError,
      );
      expect(
        () => convertBase('10', fromBase: 10, toBase: 37),
        throwsArgumentError,
      );
    });
  });

  group('Image collage', () {
    img.Image solid(int width, int height, int r, int g, int b) {
      final image = img.Image(width: width, height: height);
      img.fill(image, color: img.ColorRgb8(r, g, b));
      return image;
    }

    test('builds grid collage with spacing, background, and aspect fit', () {
      final collage = ImageCollage.build(
        [
          solid(100, 50, 200, 20, 20),
          solid(50, 100, 20, 20, 200),
          solid(100, 100, 20, 200, 20),
        ],
        columns: 2,
        spacing: 10,
        cellSize: 100,
        background: img.ColorRgb8(0, 0, 0),
      );
      expect(collage.width, 230);
      expect(collage.height, 230);
      final background = collage.getPixel(1, 1);
      expect(background.r, 0);
      // First cell starts at (10, 10), a 100x50 image is centered vertically.
      expect(collage.getPixel(10, 10).r, 0);
      final first = collage.getPixel(60, 60);
      expect(first.r, 200);
      expect(first.g, 20);
      // Second cell starts at x=120; a 50x100 image is centered horizontally.
      final second = collage.getPixel(145, 20);
      expect(second.b, 200);
      expect(second.r, 20);
      // Third image begins on the second row.
      final third = collage.getPixel(60, 170);
      expect(third.g, 200);
    });

    test('rejects empty image lists', () {
      expect(() => ImageCollage.build([]), throwsArgumentError);
    });
  });

  group('Image blur and pixelate', () {
    test('pixelates blocks using average color', () {
      final image = img.Image(width: 4, height: 4);
      img.fill(image, color: img.ColorRgb8(0, 0, 0));
      image.setPixelRgb(0, 0, 100, 100, 100);
      final pixelated = ImagePrivacy.pixelate(image, blockSize: 2);
      expect(pixelated.getPixel(0, 0).r, 25);
      expect(pixelated.getPixel(1, 1).r, 25);
      expect(pixelated.getPixel(2, 2).r, 0);
    });

    test('applies box blur with clamped edges', () {
      final image = img.Image(width: 5, height: 1);
      img.fill(image, color: img.ColorRgb8(0, 0, 0));
      image.setPixelRgb(2, 0, 100, 100, 100);
      final blurred = ImagePrivacy.blur(image, radius: 1);
      final values = [
        for (var x = 0; x < 5; x++) blurred.getPixel(x, 0).r.toInt(),
      ];
      expect(values, [0, 33, 33, 33, 0]);
    });

    test('processes bytes and rejects invalid images', () {
      final image = img.Image(width: 8, height: 8);
      img.fill(image, color: img.ColorRgb8(40, 80, 120));
      final bytes = Uint8List.fromList(img.encodePng(image));
      final png = ImagePrivacy.applyBytes(
        bytes,
        mode: ImageObscureMode.pixelate,
        strength: 4,
        outputFormat: 'png',
      );
      expect(img.decodePng(png)?.width, 8);
      final jpg = ImagePrivacy.applyBytes(
        bytes,
        mode: ImageObscureMode.blur,
        strength: 2,
      );
      expect(img.decodeJpg(jpg), isNotNull);
      expect(
        () => ImagePrivacy.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('File checksum', () {
    test('computes standard digests and normalizes comparisons', () {
      final bytes = Uint8List.fromList(utf8.encode('hello'));
      expect(computeChecksum(bytes, 'MD5'), '5d41402abc4b2a76b9719d911017c592');
      expect(
        computeChecksum(bytes, 'SHA-1'),
        'aaf4c61ddcc5e8a2dabede0f3b482cd9aea9434d',
      );
      expect(
        computeChecksum(bytes, 'SHA-256'),
        '2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824',
      );
      expect(computeChecksum(bytes, 'SHA-512').length, 128);
      expect(normalizeDigest(' AA BB\ncc '), 'aabbcc');
      expect(checksumMatches('2CF24DBA', '2cf24dba'), isTrue);
      expect(checksumMatches(' 2CF24DBA ', '2cf24dba'), isTrue);
      expect(checksumMatches('', '2cf24dba'), isFalse);
      expect(checksumMatches('abcd', '2cf24dba'), isFalse);
      expect(() => computeChecksum(bytes, 'BLAKE3'), throwsArgumentError);
    });
  });

  group('Markdown to HTML', () {
    const sample = '''
# Title

Hello **bold**, *em*, `code`, [link](https://example.com) and <script>alert(1)</script>.

- One
- Two

1. First
2. Second

> Quote **bold**

```dart
final x = 1 < 2;
```

| Name | Value |
| --- | --- |
| a | 1 |

[bad](javascript:alert(1))
''';

    test('renders blocks and inline formatting safely', () {
      final html = markdownToHtml(sample, title: 'Doc & Test');
      expect(html, startsWith('<!DOCTYPE html>'));
      expect(html, contains('<title>Doc &amp; Test</title>'));
      expect(html, contains('<h1>Title</h1>'));
      expect(html, contains('<strong>bold</strong>'));
      expect(html, contains('<em>em</em>'));
      expect(html, contains('<code>code</code>'));
      expect(html, contains('<a href="https://example.com">link</a>'));
      expect(html, contains('&lt;script&gt;alert(1)&lt;/script&gt;'));
      expect(html, contains('<ul>\n<li>One</li>\n<li>Two</li>\n</ul>'));
      expect(html, contains('<ol>\n<li>First</li>\n<li>Second</li>\n</ol>'));
      expect(html, contains('<blockquote>'));
      expect(
        html,
        contains(
          '<pre><code class="language-dart">final x = 1 &lt; 2;</code></pre>',
        ),
      );
      expect(html, contains('<table>'));
      expect(html, contains('<th>Name</th>'));
      expect(html, contains('<td>a</td>'));
      expect(html, contains('<a href="#">bad</a>'));
      expect(html, isNot(contains('javascript:')));
    });

    test('supports fragments and empty input', () {
      final fragment = markdownToHtml('## Sub\n\nText', fullDocument: false);
      expect(fragment, '<h2>Sub</h2>\n<p>Text</p>');
      expect(fragment, isNot(contains('<html')));
      final empty = markdownToHtml('');
      expect(empty, contains('<body>'));
      expect(empty, contains('</body>'));
      expect(markdownToHtml('   ', fullDocument: false), '');
    });
  });

  group('SQL formatter', () {
    test('formats SELECT queries with clauses and joins', () {
      final formatted = formatSql(
        'select u.id, count(*) as total from users u left join orders o '
        'on o.user_id = u.id where u.active = true '
        'group by u.id order by total desc;',
      );
      expect(formatted, '''
SELECT
  u.id,
  COUNT(*) AS total
FROM
  users u
LEFT JOIN orders o ON o.user_id = u.id
WHERE
  u.active = TRUE
GROUP BY
  u.id
ORDER BY
  total DESC;''');

      final lower = formatSql(
        'select a from t where x = 1 and y = 2 order by a desc;',
        uppercaseKeywords: false,
      );
      expect(lower, '''
select
  a
from
  t
where
  x = 1
  and y = 2
order by
  a desc;''');
    });

    test('handles comments, strings, and minification', () {
      final commented = formatSql(
        '-- pick users\nselect name from users where name = \'Ada Lovelace\';',
      );
      expect(commented, startsWith('-- pick users\nSELECT'));
      expect(commented, contains("name = 'Ada Lovelace';"));
      expect(
        minifySql('select   a,b from   t where x = 1;'),
        'SELECT a, b FROM t WHERE x = 1;',
      );
      expect(
        minifySql('select a,b from t', uppercaseKeywords: false),
        'select a, b from t',
      );
      expect(formatSql('   '), '');
      expect(() => formatSql("select 'oops"), throwsFormatException);
      expect(() => formatSql('select /* open'), throwsFormatException);
    });
  });

  group('Color vision simulator', () {
    test('simulates color matrices and image pixels', () {
      expect(
        ColorVisionSimulator.simulateColor(
          255,
          0,
          0,
          ColorVisionType.protanopia,
        ),
        [39, 29, 0],
      );
      expect(
        ColorVisionSimulator.simulateColor(
          255,
          0,
          0,
          ColorVisionType.achromatopsia,
        ),
        [54, 54, 54],
      );
      expect(
        ColorVisionSimulator.simulateColor(
          255,
          255,
          255,
          ColorVisionType.deuteranopia,
        ),
        [255, 255, 255],
      );
      final source = img.Image(width: 2, height: 1);
      source.setPixelRgb(0, 0, 255, 0, 0);
      source.setPixelRgb(1, 0, 0, 255, 0);
      final simulated = ColorVisionSimulator.simulate(
        source,
        ColorVisionType.tritanopia,
      );
      final first = simulated.getPixel(0, 0);
      expect(first.r, 255);
      expect(first.g, 0);
      expect(first.b, closeTo(1, 1));
    });

    test('processes image bytes and rejects invalid input', () {
      final image = img.Image(width: 4, height: 4);
      img.fill(image, color: img.ColorRgb8(200, 100, 50));
      final bytes = Uint8List.fromList(img.encodePng(image));
      final png = ColorVisionSimulator.applyBytes(
        bytes,
        type: ColorVisionType.deuteranopia,
        outputFormat: 'png',
      );
      expect(img.decodePng(png)?.width, 4);
      final jpg = ColorVisionSimulator.applyBytes(bytes);
      expect(img.decodeJpg(jpg), isNotNull);
      expect(
        () => ColorVisionSimulator.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('Base32', () {
    test('encodes and decodes RFC 4648 values', () {
      final encoded = base32Encode(utf8.encode('foobar'));
      expect(encoded, 'MZXW6YTBOI======');
      expect(utf8.decode(base32Decode(encoded)), 'foobar');
      expect(base32Encode(utf8.encode('foobar'), pad: false), 'MZXW6YTBOI');
      expect(utf8.decode(base32Decode('MZXW6YTBOI')), 'foobar');
      expect(utf8.decode(base32Decode('mzxw 6ytb oi======')), 'foobar');
      expect(base32Encode(const []), '');
      expect(base32Decode(''), isEmpty);
    });

    test('rejects invalid Base32 input', () {
      expect(() => base32Decode('MZXW1==='), throwsFormatException);
      expect(() => base32Decode('A'), throwsFormatException);
      expect(() => base32Decode('MZ=XW==='), throwsFormatException);
    });
  });

  group('Find & Replace', () {
    test('performs literal, case-sensitive, and whole-word replacement', () {
      final insensitive = replaceText(
        'Hello hello HELLO',
        'hello',
        'hi',
        caseSensitive: false,
      );
      expect(insensitive.output, 'hi hi hi');
      expect(insensitive.replacements, 3);

      final sensitive = replaceText('Hello hello HELLO', 'hello', 'hi');
      expect(sensitive.output, 'Hello hi HELLO');
      expect(sensitive.replacements, 1);

      final whole = replaceText(
        'cat catalog cat',
        'cat',
        'dog',
        wholeWord: true,
      );
      expect(whole.output, 'dog catalog dog');
      expect(whole.replacements, 2);

      final literalDollar = replaceText('a', 'a', r'$1');
      expect(literalDollar.output, r'$1');
      expect(replaceText('text', '', 'x').replacements, 0);
    });

    test('supports regex groups and replacement escapes', () {
      final grouped = replaceText(
        'John 25, Jane 30',
        r'(\w+) (\d+)',
        r'$2 years: $1',
        useRegex: true,
      );
      expect(grouped.output, '25 years: John, 30 years: Jane');
      expect(grouped.replacements, 2);

      final escapes = replaceText('abc', 'b', r'[$&$$]', useRegex: true);
      expect(escapes.output, r'a[b$]c');
      expect(
        () => replaceText('abc', '[', 'x', useRegex: true),
        throwsFormatException,
      );
    });
  });

  group('XML ↔ JSON', () {
    const xml = '''
<book id="42" lang='en'>
  <title>Dexor &amp; PDF</title>
  <author>Ada</author>
  <tags>
    <tag>tools</tag>
    <tag>pdf</tag>
  </tags>
  <empty/>
</book>
''';

    test('converts XML to JSON with attributes and repeated elements', () {
      final jsonText = xmlToJsonText(xml);
      final decoded = jsonDecode(jsonText) as Map<String, dynamic>;
      final book = decoded['book'] as Map<String, dynamic>;
      expect(book['@id'], '42');
      expect(book['@lang'], 'en');
      expect(book['title'], 'Dexor & PDF');
      expect(book['author'], 'Ada');
      expect(book['tags'], {
        'tag': ['tools', 'pdf'],
      });
      expect(book['empty'], '');

      final compact = xmlToJsonText('<p>Hello <b>world</b></p>', pretty: false);
      expect(compact, '{"p":{"b":"world","#text":"Hello"}}');
      expect(
        xmlToJsonText('<root><n>1</n><n>2</n><n>3</n></root>'),
        contains('"n"'),
      );
      final triple =
          jsonDecode(xmlToJsonText('<root><n>1</n><n>2</n><n>3</n></root>'))
              as Map<String, dynamic>;
      expect((triple['root'] as Map)['n'], ['1', '2', '3']);
    });

    test('converts JSON to XML with root detection and formatting', () {
      const json = '''
{"book":{"@id":"42","title":"Dexor & PDF","tags":{"tag":["tools","pdf"]},"empty":null}}
''';
      final xmlOut = jsonToXmlText(json);
      expect(xmlOut, '''
<book id="42">
  <title>Dexor &amp; PDF</title>
  <tags>
    <tag>tools</tag>
    <tag>pdf</tag>
  </tags>
  <empty/>
</book>''');
      expect(
        jsonToXmlText('{"host":"localhost","port":8080}', rootName: 'config'),
        '''
<config>
  <host>localhost</host>
  <port>8080</port>
</config>''',
      );
      expect(jsonToXmlText('{"a":{"b":1}}', pretty: false), '<a><b>1</b></a>');
      expect(
        jsonToXmlText('[1, 2]', rootName: 'nums', pretty: false),
        '<nums><item>1</item><item>2</item></nums>',
      );
      expect(xmlToJsonText('   '), '');
      expect(jsonToXmlText('   '), '');
    });

    test('rejects malformed XML and JSON', () {
      expect(() => xmlToJsonText('<a><b></a></b>'), throwsFormatException);
      expect(() => xmlToJsonText('<a>'), throwsFormatException);
      expect(() => xmlToJsonText('<a x=1/>'), throwsFormatException);
      expect(() => xmlToJsonText('not xml'), throwsFormatException);
      expect(() => jsonToXmlText('not json'), throwsFormatException);
    });
  });

  group('Image watermark', () {
    img.Image blackImage() {
      final image = img.Image(width: 200, height: 120);
      img.fill(image, color: img.ColorRgb8(0, 0, 0));
      return image;
    }

    int maxChannel(img.Image image) {
      var maxValue = 0;
      for (var y = 0; y < image.height; y++) {
        for (var x = 0; x < image.width; x++) {
          final pixel = image.getPixel(x, y);
          final value = [
            pixel.r.toInt(),
            pixel.g.toInt(),
            pixel.b.toInt(),
          ].reduce((a, b) => a > b ? a : b);
          if (value > maxValue) maxValue = value;
        }
      }
      return maxValue;
    }

    test('draws positioned, semi-transparent text watermarks', () {
      final opaque = ImageWatermark.apply(
        blackImage(),
        text: 'TEST',
        position: ImageWatermarkPosition.bottomRight,
        size: ImageWatermarkSize.large,
        opacity: 1.0,
        margin: 10,
      );
      expect(opaque.width, 200);
      expect(opaque.height, 120);
      expect(maxChannel(opaque), greaterThan(200));
      expect(opaque.getPixel(0, 0).r, 0);

      final faded = ImageWatermark.apply(
        blackImage(),
        text: 'TEST',
        position: ImageWatermarkPosition.bottomRight,
        size: ImageWatermarkSize.large,
        opacity: 0.25,
        margin: 10,
      );
      final fadedMax = maxChannel(faded);
      expect(fadedMax, greaterThan(0));
      expect(fadedMax, lessThan(maxChannel(opaque)));

      final centered = ImageWatermark.apply(
        blackImage(),
        text: 'A',
        position: ImageWatermarkPosition.center,
        size: ImageWatermarkSize.large,
        opacity: 1.0,
      );
      expect(maxChannel(centered), greaterThan(0));
    });

    test('processes image bytes and validates input', () {
      final bytes = Uint8List.fromList(img.encodePng(blackImage()));
      final png = ImageWatermark.applyBytes(
        bytes,
        text: 'X',
        opacity: 0.8,
        outputFormat: 'png',
      );
      expect(img.decodePng(png)?.width, 200);
      final jpg = ImageWatermark.applyBytes(bytes, text: 'X');
      expect(img.decodeJpg(jpg), isNotNull);
      expect(
        () => ImageWatermark.apply(blackImage(), text: '   '),
        throwsArgumentError,
      );
      expect(
        () =>
            ImageWatermark.applyBytes(Uint8List.fromList([1, 2, 3]), text: 'X'),
        throwsFormatException,
      );
    });
  });

  group('TOTP Generator', () {
    String secretFor(String seed) => base32Encode(utf8.encode(seed));

    test('matches RFC 6238 test vectors', () {
      final t = DateTime.utc(1970, 1, 1, 0, 0, 59);
      expect(
        generateTotp(
          secret: secretFor('12345678901234567890'),
          time: t,
          digits: 8,
        ),
        '94287082',
      );
      expect(
        generateTotp(
          secret: secretFor('12345678901234567890123456789012'),
          time: t,
          digits: 8,
          algorithm: TotpAlgorithm.sha256,
        ),
        '46119246',
      );
      expect(
        generateTotp(
          secret: secretFor(
            '1234567890123456789012345678901234567890123456789012345678901234',
          ),
          time: t,
          digits: 8,
          algorithm: TotpAlgorithm.sha512,
        ),
        '90693936',
      );
      final later = DateTime.utc(2005, 3, 18, 1, 58, 29);
      expect(
        generateTotp(
          secret: secretFor('12345678901234567890'),
          time: later,
          digits: 8,
        ),
        '07081804',
      );
    });

    test('computes remaining time and rejects invalid settings', () {
      expect(
        totpRemaining(DateTime.utc(1970, 1, 1, 0, 0, 59), period: 30).inSeconds,
        1,
      );
      expect(
        totpRemaining(DateTime.utc(1970, 1, 1, 0, 1, 0), period: 30).inSeconds,
        30,
      );
      final secret = secretFor('12345678901234567890');
      final now = DateTime.utc(2024, 1, 1);
      expect(generateTotp(secret: secret, time: now), hasLength(6));
      expect(() => generateTotp(secret: '', time: now), throwsFormatException);
      expect(
        () => generateTotp(secret: 'INVALID1', time: now),
        throwsFormatException,
      );
      expect(
        () => generateTotp(secret: secret, time: now, period: 0),
        throwsArgumentError,
      );
      expect(
        () => generateTotp(secret: secret, time: now, digits: 5),
        throwsArgumentError,
      );
    });
  });

  group('TOML ↔ JSON', () {
    const toml = r'''
# sample config
title = "Dexor & PDF"
enabled = true
ports = [8080, 8081]
ratio = 1_000.5
hex = 0xFF
date = 1979-05-27

[server]
host = 'localhost'
port = 8080
tags = ["web", "local"]

[server.tls]
enabled = true
paths = [
  "/a",
  "/b", # trailing comment
]

[[users]]
name = "Ada"
roles = ["admin"]

[[users]]
name = "Grace"
inline = { role = "dev", active = true }
''';

    test('parses TOML tables, arrays, dotted keys, and inline tables', () {
      final decoded = jsonDecode(tomlToJsonText(toml)) as Map<String, dynamic>;
      expect(decoded['title'], 'Dexor & PDF');
      expect(decoded['enabled'], true);
      expect(decoded['ports'], [8080, 8081]);
      expect(decoded['ratio'], 1000.5);
      expect(decoded['hex'], 255);
      expect(decoded['date'], '1979-05-27');
      final server = decoded['server'] as Map<String, dynamic>;
      expect(server['host'], 'localhost');
      expect(server['port'], 8080);
      expect(server['tags'], ['web', 'local']);
      expect((server['tls'] as Map)['enabled'], true);
      expect((server['tls'] as Map)['paths'], ['/a', '/b']);
      final users = decoded['users'] as List;
      expect(users, hasLength(2));
      expect((users[0] as Map)['name'], 'Ada');
      expect((users[1] as Map)['inline'], {'role': 'dev', 'active': true});
      expect(tomlToJsonText('a=1', pretty: false), '{"a":1}');
      expect(tomlToJsonText('   '), '');
      expect(
        (jsonDecode(tomlToJsonText('a.b = 2\nquoted."key name" = "v"'))
            as Map)['a'],
        {'b': 2},
      );
    });

    test('converts JSON objects to TOML and round-trips', () {
      const json = '''
{"title":"Dexor","count":3,"tags":["a","b"],"server":{"host":"localhost","port":8080},"users":[{"name":"Ada"},{"name":"Grace"}]}
''';
      expect(jsonToTomlText(json), '''
title = "Dexor"
count = 3
tags = ["a", "b"]

[server]
host = "localhost"
port = 8080

[[users]]
name = "Ada"

[[users]]
name = "Grace"''');
      expect(jsonToTomlText('{"a b":1}'), '"a b" = 1');
      expect(jsonToTomlText('{"empty":{}}'), '[empty]');
      expect(jsonToTomlText('{"value":1.5}'), 'value = 1.5');
      expect(jsonToTomlText('   '), '');
      final roundTrip =
          jsonDecode(tomlToJsonText(jsonToTomlText('{"a":{"b":1},"c":[1,2]}')))
              as Map<String, dynamic>;
      expect(roundTrip, {
        'a': {'b': 1},
        'c': [1, 2],
      });
      expect(() => jsonToTomlText('{"value":null}'), throwsFormatException);
    });

    test('rejects malformed TOML and invalid JSON roots', () {
      expect(() => tomlToJsonText('a ='), throwsFormatException);
      expect(() => tomlToJsonText('a = [1, 2'), throwsFormatException);
      expect(() => tomlToJsonText('a = 1\na = 2'), throwsFormatException);
      expect(() => tomlToJsonText('a = "unterminated'), throwsFormatException);
      expect(() => tomlToJsonText('[table'), throwsFormatException);
      expect(() => jsonToTomlText('[1, 2]'), throwsFormatException);
      expect(() => jsonToTomlText('not json'), throwsFormatException);
      expect(
        () => jsonToTomlText('{"mixed":[1,{"a":2}]}'),
        throwsFormatException,
      );
    });
  });

  group('CSS Formatter', () {
    test('formats nested CSS rules and selectors', () {
      expect(formatCssText('body{color:red;margin:0px}'), '''
body {
  color: red;
  margin: 0px;
}''');
      expect(formatCssText('@media (max-width: 600px){.a{color:#fff}}'), '''
@media (max-width: 600px) {
  .a {
    color: #fff;
  }
}''');
      expect(
        formatCssText(
          '/* header */\na,b>c+d~e{font-size:12px;background:url("a b.png")}',
        ),
        '''
/* header */
a, b > c + d ~ e {
  font-size: 12px;
  background: url("a b.png");
}''',
      );
      expect(formatCssText(''), '');
    });

    test('minifies CSS safely', () {
      expect(
        formatCssText(
          'body { color: red; margin: 0px; /* comment */ }',
          minify: true,
        ),
        'body{color:red;margin:0px}',
      );
      expect(
        formatCssText(
          '.a > .b, .c { width: calc(100% - 10px); content: "a; b"; }',
          minify: true,
        ),
        '.a>.b,.c{width:calc(100% - 10px);content:"a; b"}',
      );
      expect(formatCssText('   ', minify: true), '');
    });

    test('rejects malformed CSS', () {
      expect(() => formatCssText('a{color:red'), throwsFormatException);
      expect(() => formatCssText('a{color:red}}'), throwsFormatException);
      expect(() => formatCssText('a{content:"oops}'), throwsFormatException);
      expect(() => formatCssText('a{/* unclosed'), throwsFormatException);
      expect(() => formatCssText('a{width:calc(1px}'), throwsFormatException);
    });
  });

  group('Image Compare', () {
    img.Image whiteImage(int width, int height) {
      final image = img.Image(width: width, height: height);
      img.fill(image, color: img.ColorRgb8(255, 255, 255));
      return image;
    }

    test('detects changed pixels and renders a difference image', () {
      final first = whiteImage(10, 10);
      final second = whiteImage(10, 10);
      second.setPixelRgb(2, 3, 0, 0, 0);
      final result = ImageCompare.compare(first, second);
      expect(result.width, 10);
      expect(result.height, 10);
      expect(result.totalPixels, 100);
      expect(result.changedPixels, 1);
      expect(result.percentChanged, closeTo(1, 0.001));
      expect(result.maxChannelDifference, 255);
      expect(result.meanDifference, closeTo(2.55, 0.001));
      expect(result.identical, isFalse);
      final changedPixel = result.diffImage.getPixel(2, 3);
      expect([changedPixel.r, changedPixel.g, changedPixel.b], [255, 0, 0]);
      final unchangedPixel = result.diffImage.getPixel(0, 0);
      expect(
        [unchangedPixel.r, unchangedPixel.g, unchangedPixel.b],
        [245, 245, 245],
      );
    });

    test('applies thresholds and handles different image sizes', () {
      final first = img.Image(width: 4, height: 4);
      img.fill(first, color: img.ColorRgb8(0, 0, 0));
      final second = img.Image(width: 4, height: 4);
      img.fill(second, color: img.ColorRgb8(10, 10, 10));

      final ignored = ImageCompare.compare(first, second, threshold: 10);
      expect(ignored.changedPixels, 0);
      expect(ignored.identical, isTrue);
      final flagged = ImageCompare.compare(first, second, threshold: 9);
      expect(flagged.changedPixels, 16);

      final differentSize = ImageCompare.compare(
        first,
        whiteImage(6, 5),
        threshold: 255,
      );
      expect(differentSize.width, 6);
      expect(differentSize.height, 5);
      expect(differentSize.totalPixels, 30);
      expect(differentSize.changedPixels, 14);
      expect(differentSize.diffImage.getPixel(5, 4).r, 255);
    });

    test('compares image bytes and rejects invalid data', () {
      final firstBytes = ImageCompare.encodePng(whiteImage(5, 5));
      final second = whiteImage(5, 5);
      second.setPixelRgb(1, 1, 0, 0, 0);
      final secondBytes = ImageCompare.encodePng(second);
      final result = ImageCompare.compareBytes(firstBytes, secondBytes);
      expect(result.changedPixels, 1);
      expect(
        () => ImageCompare.compareBytes(
          Uint8List.fromList([1, 2, 3]),
          secondBytes,
        ),
        throwsFormatException,
      );
    });
  });

  group('Barcode Generator', () {
    test('encodes Code 39 patterns and renders PNG barcodes', () {
      const stopStartPattern = '100010111011101';
      const zeroPattern = '101000111011101';
      final pattern = BarcodeGenerator.code39Pattern('0');
      expect(pattern.length, 47);
      expect(pattern.startsWith(stopStartPattern), isTrue);
      expect(pattern.endsWith(stopStartPattern), isTrue);
      expect(
        pattern,
        '$stopStartPattern${'0'}$zeroPattern${'0'}$stopStartPattern',
      );
      expect(
        BarcodeGenerator.code39Pattern('a'),
        BarcodeGenerator.code39Pattern('A'),
      );
      expect(() => BarcodeGenerator.code39Pattern(''), throwsFormatException);
      expect(() => BarcodeGenerator.code39Pattern('A@'), throwsFormatException);
      expect(() => BarcodeGenerator.code39Pattern('A*'), throwsFormatException);

      final image = BarcodeGenerator.renderCode39('DEXOR', moduleWidth: 2);
      expect(image.width, (16 * 7 - 1 + 20) * 2);
      expect(image.height, 120);
      expect(image.getPixel(0, 0).r, 255);
      var blackPixels = 0;
      for (var x = 0; x < image.width; x++) {
        if (image.getPixel(x, image.height ~/ 2).r == 0) blackPixels++;
      }
      expect(blackPixels, greaterThan(0));
      final png = BarcodeGenerator.encodePng(image);
      expect(img.decodePng(png)?.width, image.width);
    });

    test('validates EAN-13 check digits and renders module patterns', () {
      expect(BarcodeGenerator.ean13Digits('400638133393'), '4006381333931');
      expect(BarcodeGenerator.ean13Digits('4006381333931'), '4006381333931');
      expect(
        () => BarcodeGenerator.ean13Digits('4006381333932'),
        throwsFormatException,
      );
      expect(
        () => BarcodeGenerator.ean13Digits('12345'),
        throwsFormatException,
      );
      expect(
        () => BarcodeGenerator.ean13Digits('40063813339a'),
        throwsFormatException,
      );

      final pattern = BarcodeGenerator.ean13Pattern('4006381333931');
      expect(pattern.length, 95);
      expect(pattern.startsWith('101'), isTrue);
      expect(pattern.endsWith('101'), isTrue);
      expect(pattern.substring(45, 50), '01010');
      expect(RegExp(r'^[01]+$').hasMatch(pattern), isTrue);

      final image = BarcodeGenerator.render(
        '4006381333931',
        BarcodeFormat.ean13,
        moduleWidth: 3,
        height: 140,
      );
      expect(image.width, (95 + 20) * 3);
      expect(image.height, 140);
      expect(image.getPixel(0, 0).r, 255);
      var blackPixels = 0;
      for (var x = 0; x < image.width; x++) {
        if (image.getPixel(x, image.height ~/ 2).r == 0) blackPixels++;
      }
      expect(blackPixels, greaterThan(0));
      expect(
        () => BarcodeGenerator.render('BAD', BarcodeFormat.ean13),
        throwsFormatException,
      );
    });
  });

  group('Text Cipher', () {
    test('supports ROT13, ROT47, Caesar, and Atbash', () {
      expect(
        transformCipher('Hello, World!', TextCipherType.rot13),
        'Uryyb, Jbeyq!',
      );
      expect(
        transformCipher('Uryyb, Jbeyq!', TextCipherType.rot13),
        'Hello, World!',
      );
      expect(transformCipher('Hello', TextCipherType.rot47), 'w6==@');
      expect(transformCipher('w6==@', TextCipherType.rot47), 'Hello');
      expect(transformCipher('Abc é', TextCipherType.rot47), 'p34 é');

      expect(
        transformCipher('Hello, World!', TextCipherType.caesar, shift: 3),
        'Khoor, Zruog!',
      );
      expect(
        transformCipher(
          'Khoor, Zruog!',
          TextCipherType.caesar,
          shift: 3,
          decode: true,
        ),
        'Hello, World!',
      );
      expect(transformCipher('abc', TextCipherType.caesar, shift: 29), 'def');
      expect(transformCipher('abc', TextCipherType.caesar, shift: -1), 'zab');
      expect(
        transformCipher('Hello, World!', TextCipherType.atbash),
        'Svool, Dliow!',
      );
      expect(
        transformCipher('Svool, Dliow!', TextCipherType.atbash),
        'Hello, World!',
      );
    });
  });

  group('Data Extractor', () {
    const text = '''
Contact ada@example.com or grace@sub.example.org.
Visit https://dexor.app/docs?x=1. Also http://www.example.org/path,
IPs: 192.168.1.10, 999.1.2.3, 010.0.0.1, and 8.8.8.8.
UUID: 550e8400-e29b-41d4-a716-446655440000 (repeat 550e8400-e29b-41d4-a716-446655440000)
Colors: #fff, #3B82F6, #1234567.
''';

    test('extracts emails, URLs, domains, IPs, UUIDs, and hex colors', () {
      final data = extractData(text);
      expect(data.emails, ['ada@example.com', 'grace@sub.example.org']);
      expect(data.urls, [
        'https://dexor.app/docs?x=1',
        'http://www.example.org/path',
      ]);
      expect(data.domains, [
        'example.com',
        'sub.example.org',
        'dexor.app',
        'example.org',
      ]);
      expect(data.ipv4, ['192.168.1.10', '8.8.8.8']);
      expect(data.uuids, ['550e8400-e29b-41d4-a716-446655440000']);
      expect(data.hexColors, ['#fff', '#3B82F6']);
      expect(data.total, 13);
      expect(data.isEmpty, isFalse);
      final report = data.asText();
      expect(report, contains('Emails (2)'));
      expect(report, contains('IPv4 addresses (2)'));
      expect(report, contains('#3B82F6'));
    });

    test('handles IP URLs, empty text, and deduplication', () {
      final data = extractData(
        'http://10.0.0.1:8080/api and http://10.0.0.1:8080/api '
        'then mail a@b.co and a@b.co #abc #abc',
      );
      expect(data.urls, ['http://10.0.0.1:8080/api']);
      expect(data.ipv4, ['10.0.0.1']);
      expect(data.domains, ['b.co']);
      expect(data.emails, ['a@b.co']);
      expect(data.hexColors, ['#abc']);
      final empty = extractData('nothing to extract here');
      expect(empty.isEmpty, isTrue);
      expect(empty.total, 0);
      expect(empty.asText(), '');
    });
  });

  group('Image Frame', () {
    img.Image blackImage(int width, int height) {
      final image = img.Image(width: width, height: height);
      img.fill(image, color: img.ColorRgb8(0, 0, 0));
      return image;
    }

    test('adds borders and rounds corners', () {
      final framed = ImageFrame.apply(
        blackImage(10, 10),
        borderWidth: 5,
        red: 255,
        green: 0,
        blue: 0,
      );
      expect(framed.width, 20);
      expect(framed.height, 20);
      final corner = framed.getPixel(0, 0);
      expect([corner.r, corner.g, corner.b, corner.a], [255, 0, 0, 255]);
      final center = framed.getPixel(5, 5);
      expect([center.r, center.g, center.b], [0, 0, 0]);
      final edge = framed.getPixel(14, 14);
      expect([edge.r, edge.g, edge.b], [0, 0, 0]);

      final rounded = ImageFrame.apply(
        blackImage(10, 10),
        borderWidth: 0,
        cornerRadius: 5,
      );
      expect(rounded.width, 10);
      expect(rounded.getPixel(0, 0).a, 0);
      expect(rounded.getPixel(5, 5).a, 255);

      expect(
        () => ImageFrame.apply(blackImage(10, 10), borderWidth: -1),
        throwsArgumentError,
      );
      expect(
        () => ImageFrame.apply(blackImage(10, 10), red: 300),
        throwsArgumentError,
      );
    });

    test('processes PNG/JPG bytes and rejects invalid images', () {
      final pngBytes = Uint8List.fromList(img.encodePng(blackImage(8, 8)));
      final png = ImageFrame.applyBytes(
        pngBytes,
        borderWidth: 4,
        red: 10,
        green: 20,
        blue: 30,
        cornerRadius: 6,
        outputFormat: 'png',
      );
      final decodedPng = img.decodePng(png);
      expect(decodedPng?.width, 16);
      expect(decodedPng?.getPixel(0, 0).a, 0);
      final jpg = ImageFrame.applyBytes(
        pngBytes,
        borderWidth: 4,
        cornerRadius: 6,
        outputFormat: 'jpg',
      );
      final decodedJpg = img.decodeJpg(jpg);
      expect(decodedJpg?.width, 16);
      expect(
        () => ImageFrame.applyBytes(
          Uint8List.fromList([1, 2, 3]),
          borderWidth: 4,
        ),
        throwsFormatException,
      );
    });
  });

  group('HTML Formatter', () {
    test('formats nested HTML, inline content, comments, and raw blocks', () {
      expect(formatHtmlText('<div><p>Hello <b>world</b></p></div>'), '''
<div>
  <p>
    Hello <b>world</b>
  </p>
</div>''');
      expect(
        formatHtmlText(
          '<!DOCTYPE html><html><head><title>Dexor</title>'
          '<meta charset="utf-8"></head><body class="main">'
          '<!-- intro --><img src="a.png" alt="a > b"></body></html>',
        ),
        '''
<!DOCTYPE html>
<html>
  <head>
    <title>Dexor</title>
    <meta charset="utf-8">
  </head>
  <body class="main">
    <!-- intro -->
    <img src="a.png" alt="a > b">
  </body>
</html>''',
      );
      expect(formatHtmlText('<script>if (a < b) { log("ok"); }</script>'), '''
<script>
  if (a < b) { log("ok"); }
</script>''');
      expect(
        formatHtmlText('<p>Hello <b>world</b> and <i>friends</i></p>'),
        '<p>\n  Hello <b>world</b> and <i>friends</i>\n</p>',
      );
      expect(formatHtmlText('   '), '');
      expect(
        formatHtmlText('<input   disabled   class = "a b" />'),
        '<input disabled class="a b">',
      );
    });

    test('minifies HTML while preserving meaningful inline spacing', () {
      const source = '''
<!DOCTYPE html>
<html>
  <head>
    <title>Dexor</title>
  </head>
  <body>
    <p>Hello <b>world</b></p>
    <!-- comment -->
    <span>a</span> <span>b</span>
    <img src="a.png" alt="a > b">
  </body>
</html>
''';
      expect(
        formatHtmlText(source, minify: true),
        '<!DOCTYPE html><html><head><title>Dexor</title></head><body>'
        '<p>Hello <b>world</b></p>'
        '<span>a</span> <span>b</span> '
        '<img src="a.png" alt="a > b"></body></html>',
      );
      expect(
        formatHtmlText('<script>let x = 1;\n</script>', minify: true),
        '<script>let x = 1;\n</script>',
      );
      expect(formatHtmlText('  \n  ', minify: true), '');
    });

    test('rejects malformed HTML', () {
      expect(() => formatHtmlText('<!-- unclosed'), throwsFormatException);
      expect(() => formatHtmlText('<div class="x>'), throwsFormatException);
      expect(() => formatHtmlText('<script>let x = 1;'), throwsFormatException);
      expect(() => formatHtmlText('</>'), throwsFormatException);
      expect(() => formatHtmlText('<div><p>x</div>'), isNot(throwsA(anything)));
    });
  });

  group('JSONPath Tester', () {
    const document = '''
{
  "store": {
    "book": [
      {"title": "A", "price": 8, "author": {"name": "Ann"}},
      {"title": "B", "price": 15, "author": {"name": "Bob"}},
      {"title": "C", "price": 5, "author": {"name": "Cat"}}
    ],
    "bicycle": {"color": "red", "price": 20}
  },
  "ids": [10, 20, 30]
}
''';
    final root = jsonDecode(document);

    test('queries properties, indexes, slices, wildcards, and unions', () {
      expect(jsonPathQuery(root, r'$.store.book[*].title'), ['A', 'B', 'C']);
      expect(jsonPathQuery(root, r'$.store.book[0].title'), ['A']);
      expect(jsonPathQuery(root, r'$.store.book[-1].title'), ['C']);
      expect(jsonPathQuery(root, r'$.ids[1:3]'), [20, 30]);
      expect(jsonPathQuery(root, r'$.ids[-2:]'), [20, 30]);
      expect(jsonPathQuery(root, r'$.ids[0,2]'), [10, 30]);
      expect(jsonPathQuery(root, r'$["store"]["bicycle"]["color"]'), ['red']);
      expect(jsonPathQuery(root, r"$['store']['bicycle']['color']"), ['red']);
      expect(jsonPathQuery(root, r'$.store.bicycle.*'), ['red', 20]);
      expect(jsonPathQuery(root, r'$.missing'), isEmpty);
      expect(jsonPathQuery(root, r'$'), [root]);
    });

    test('evaluates recursive descent, filters, and paths', () {
      expect(jsonPathQuery(root, r'$..price'), [8, 15, 5, 20]);
      expect(jsonPathQuery(root, r'$.store.book[?(@.price > 7)].title'), [
        'A',
        'B',
      ]);
      expect(
        jsonPathQuery(root, r"$.store.book[?(@.author.name == 'Bob')].title"),
        ['B'],
      );
      expect(jsonPathQuery(root, r'$.store.book[?(@.title)].title'), [
        'A',
        'B',
        'C',
      ]);
      expect(jsonPathQuery(root, r'$.store.book[?(@.price != 15)].title'), [
        'A',
        'C',
      ]);
      final matches = jsonPathMatches(root, r'$.ids[*]');
      expect(matches.map((match) => match.path).toList(), [
        r'$.ids[0]',
        r'$.ids[1]',
        r'$.ids[2]',
      ]);
      expect(matches.map((match) => match.value).toList(), [10, 20, 30]);
      expect(jsonPathQuery(root, r'$..title'), ['A', 'B', 'C']);
    });

    test('rejects malformed JSONPath expressions', () {
      expect(() => jsonPathQuery(root, ''), throwsFormatException);
      expect(() => jsonPathQuery(root, 'store.book'), throwsFormatException);
      expect(() => jsonPathQuery(root, r'$.'), throwsFormatException);
      expect(() => jsonPathQuery(root, r'$.store['), throwsFormatException);
      expect(
        () => jsonPathQuery(root, r'$.store.book[?(@.price >)]'),
        throwsFormatException,
      );
      expect(
        () => jsonPathQuery(root, r'$.store.book[?(@.price = 5)]'),
        throwsFormatException,
      );
      expect(() => jsonPathQuery(root, r'$[abc]'), throwsFormatException);
      expect(
        () => jsonPathQuery(root, r'$.store.book[0,abc]'),
        throwsFormatException,
      );
    });
  });

  group('JSON Schema Validator', () {
    final schema = {
      'type': 'object',
      'required': ['name', 'age'],
      'additionalProperties': false,
      'properties': {
        'name': {'type': 'string', 'minLength': 2, 'pattern': '^[A-Z]'},
        'age': {'type': 'integer', 'minimum': 0, 'maximum': 150},
        'role': {
          'enum': ['admin', 'user'],
        },
        'tags': {
          'type': 'array',
          'items': {'type': 'string'},
          'uniqueItems': true,
          'minItems': 1,
        },
        'address': {
          'type': 'object',
          'properties': {
            'city': {'type': 'string'},
          },
        },
      },
    };

    bool hasMessage(List<SchemaValidationError> errors, String text) =>
        errors.any((error) => error.message.contains(text));

    test('accepts valid instances and reports detailed errors', () {
      final valid = {
        'name': 'Ada',
        'age': 36,
        'role': 'admin',
        'tags': ['a', 'b'],
        'address': {'city': 'London'},
      };
      expect(validateJsonSchema(valid, schema), isEmpty);

      final missing = validateJsonSchema({'role': 'admin'}, schema);
      expect(hasMessage(missing, 'missing required property "name"'), isTrue);
      expect(hasMessage(missing, 'missing required property "age"'), isTrue);

      final badName = validateJsonSchema({'name': 'a', 'age': 36}, schema);
      expect(hasMessage(badName, 'at least 2 characters'), isTrue);
      expect(hasMessage(badName, 'must match pattern'), isTrue);
      expect(badName.every((error) => error.path == r'$.name'), isTrue);

      final badAge = validateJsonSchema({'name': 'Ada', 'age': 1.5}, schema);
      expect(hasMessage(badAge, 'expected type integer'), isTrue);
      final negativeAge = validateJsonSchema({
        'name': 'Ada',
        'age': -5,
      }, schema);
      expect(hasMessage(negativeAge, 'must be >= 0'), isTrue);
      expect(negativeAge.first.path, r'$.age');

      final extra = validateJsonSchema({
        'name': 'Ada',
        'age': 36,
        'nickname': 'x',
      }, schema);
      expect(hasMessage(extra, 'additional property is not allowed'), isTrue);
      expect(extra.first.path, r'$.nickname');

      final badRole = validateJsonSchema({
        'name': 'Ada',
        'age': 36,
        'role': 'owner',
      }, schema);
      expect(hasMessage(badRole, 'enum'), isTrue);

      final badTags = validateJsonSchema({
        'name': 'Ada',
        'age': 36,
        'tags': ['x', 'x'],
      }, schema);
      expect(hasMessage(badTags, 'unique'), isTrue);
      final emptyTags = validateJsonSchema({
        'name': 'Ada',
        'age': 36,
        'tags': [],
      }, schema);
      expect(hasMessage(emptyTags, 'at least 1 items'), isTrue);
      final wrongItem = validateJsonSchema({
        'name': 'Ada',
        'age': 36,
        'tags': [1],
      }, schema);
      expect(wrongItem.any((error) => error.path == r'$.tags[0]'), isTrue);
      expect(hasMessage(wrongItem, 'expected type string'), isTrue);

      final nested = validateJsonSchema({
        'name': 'Ada',
        'age': 36,
        'address': {'city': 42},
      }, schema);
      expect(nested.single.path, r'$.address.city');
      expect(hasMessage(nested, 'expected type string'), isTrue);
    });

    test('supports refs, combinators, conditions, and boolean schemas', () {
      final refSchema = {
        'definitions': {
          'positive': {'type': 'number', 'exclusiveMinimum': 0},
        },
        'type': 'object',
        'properties': {
          'value': {r'$ref': '#/definitions/positive'},
        },
      };
      expect(validateJsonSchema({'value': 2}, refSchema), isEmpty);
      final refErrors = validateJsonSchema({'value': 0}, refSchema);
      expect(refErrors.single.path, r'$.value');
      expect(refErrors.single.message, contains('> 0'));
      expect(
        () => validateJsonSchema(1, {r'$ref': '#/missing'}),
        throwsFormatException,
      );

      final anyOf = {
        'anyOf': [
          {'type': 'string'},
          {'type': 'integer'},
        ],
      };
      expect(validateJsonSchema('a', anyOf), isEmpty);
      expect(validateJsonSchema(2, anyOf), isEmpty);
      expect(hasMessage(validateJsonSchema(true, anyOf), 'anyOf'), isTrue);

      final oneOf = {
        'oneOf': [
          {'type': 'number'},
          {'type': 'integer'},
        ],
      };
      expect(validateJsonSchema(1.5, oneOf), isEmpty);
      expect(hasMessage(validateJsonSchema(1, oneOf), 'matched 2'), isTrue);

      final allOf = {
        'allOf': [
          {'type': 'integer'},
          {'minimum': 5},
        ],
      };
      expect(validateJsonSchema(6, allOf), isEmpty);
      expect(hasMessage(validateJsonSchema(3, allOf), '>= 5'), isTrue);

      final notSchema = {
        'not': {'type': 'string'},
      };
      expect(validateJsonSchema(5, notSchema), isEmpty);
      expect(hasMessage(validateJsonSchema('x', notSchema), 'not'), isTrue);

      final conditional = {
        'type': 'object',
        'if': {
          'properties': {
            'kind': {'const': 'a'},
          },
          'required': ['kind'],
        },
        'then': {
          'required': ['aVal'],
        },
        'else': {
          'required': ['bVal'],
        },
      };
      expect(
        validateJsonSchema({'kind': 'a', 'aVal': 1}, conditional),
        isEmpty,
      );
      expect(
        validateJsonSchema({'kind': 'b', 'bVal': 2}, conditional),
        isEmpty,
      );
      expect(
        hasMessage(
          validateJsonSchema({'kind': 'a'}, conditional),
          'missing required property "aVal"',
        ),
        isTrue,
      );
      expect(
        hasMessage(
          validateJsonSchema({'kind': 'b'}, conditional),
          'missing required property "bVal"',
        ),
        isTrue,
      );

      expect(validateJsonSchema(42, true), isEmpty);
      final booleanSchemaErrors = validateJsonSchema(42, false);
      expect(booleanSchemaErrors, hasLength(1));
      expect(booleanSchemaErrors.single.message, contains('does not allow'));
    });

    test('supports array, object, and numeric constraints', () {
      final arraySchema = {
        'type': 'array',
        'items': [
          {'type': 'string'},
          {'type': 'integer'},
        ],
        'additionalItems': false,
        'contains': {'type': 'integer'},
      };
      expect(validateJsonSchema(['a', 1], arraySchema), isEmpty);
      final extraItem = validateJsonSchema(['a', 1, true], arraySchema);
      expect(extraItem.any((error) => error.path == r'$[2]'), isTrue);
      expect(hasMessage(extraItem, 'additional items'), isTrue);
      final noContains = validateJsonSchema(['a', 2.5], arraySchema);
      expect(hasMessage(noContains, 'contains'), isTrue);
      expect(hasMessage(noContains, 'expected type integer'), isTrue);

      final objectSchema = {
        'type': 'object',
        'patternProperties': {
          '^x-': {'type': 'string'},
        },
        'additionalProperties': false,
        'minProperties': 1,
      };
      expect(validateJsonSchema({'x-a': 'ok'}, objectSchema), isEmpty);
      expect(
        validateJsonSchema({}, objectSchema).single.message,
        contains('at least 1 properties'),
      );
      expect(validateJsonSchema({'y': 1}, objectSchema).single.path, r'$.y');
      expect(
        validateJsonSchema({'x-a': 1}, objectSchema).single.message,
        contains('expected type string'),
      );

      final typedAdditional = {
        'type': 'object',
        'properties': {
          'a': {'type': 'string'},
        },
        'additionalProperties': {'type': 'integer'},
      };
      expect(validateJsonSchema({'a': 'x', 'b': 2}, typedAdditional), isEmpty);
      expect(
        validateJsonSchema({'a': 'x', 'b': 'y'}, typedAdditional).single.path,
        r'$.b',
      );

      expect(validateJsonSchema(9, {'multipleOf': 3}), isEmpty);
      expect(
        hasMessage(validateJsonSchema(10, {'multipleOf': 3}), 'multiple'),
        isTrue,
      );
      expect(
        hasMessage(validateJsonSchema(5, {'exclusiveMaximum': 5}), '< 5'),
        isTrue,
      );
      expect(hasMessage(validateJsonSchema(5, {'maximum': 4}), '<= 4'), isTrue);
    });

    test('rejects invalid schema definitions', () {
      expect(() => validateJsonSchema(1, {'type': 5}), throwsFormatException);
      expect(
        () => validateJsonSchema('a', {'pattern': '['}),
        throwsFormatException,
      );
      expect(() => validateJsonSchema([], {'items': 5}), throwsFormatException);
      expect(
        () => validateJsonSchema({}, {'required': 'name'}),
        throwsFormatException,
      );
      expect(
        () => validateJsonSchema(1, 'not a schema'),
        throwsFormatException,
      );
    });
  });

  group('Base58', () {
    test('encodes and decodes Bitcoin Base58 values', () {
      expect(base58Encode([]), '');
      expect(base58Encode([0]), '1');
      expect(base58Encode([0, 0]), '11');
      expect(base58Encode([0, 0, 1]), '112');
      expect(base58Encode(utf8.encode('hello world')), 'StV1DL6CwTryKyV');
      expect(base58Decode(''), isEmpty);
      expect(base58Decode('1'), [0]);
      expect(base58Decode('11'), [0, 0]);
      expect(base58Decode('112'), [0, 0, 1]);
      expect(utf8.decode(base58Decode('StV1DL6CwTryKyV')), 'hello world');
      expect(base58Decode(' StV1DL6CwTryKy V '), utf8.encode('hello world'));
      final bytes = List<int>.generate(40, (index) => (index * 37) & 255);
      expect(base58Decode(base58Encode(bytes)), bytes);
    });

    test('rejects invalid Base58 characters', () {
      expect(() => base58Decode('0'), throwsFormatException);
      expect(() => base58Decode('O'), throwsFormatException);
      expect(() => base58Decode('I'), throwsFormatException);
      expect(() => base58Decode('l'), throwsFormatException);
      expect(() => base58Decode('abc+'), throwsFormatException);
    });
  });

  group('Markdown Table Generator', () {
    test('generates aligned Markdown tables with escaping', () {
      expect(
        generateMarkdownTable([
          ['Name', 'Age'],
          ['Alice', '30'],
        ]),
        '| Name  | Age |\n'
        '| :---- | :-- |\n'
        '| Alice | 30  |',
      );
      expect(
        generateMarkdownTable([
          ['A', 'B'],
          ['1', '2'],
        ], alignment: 'right'),
        '| A   | B   |\n'
        '| --: | --: |\n'
        '| 1   | 2   |',
      );
      expect(
        generateMarkdownTable([
          ['A', 'B'],
          ['1', '2'],
        ], alignment: 'center'),
        '| A   | B   |\n'
        '| :-: | :-: |\n'
        '| 1   | 2   |',
      );
      final escaped = generateMarkdownTable([
        ['Field', 'Value'],
        ['a', 'b|c\nd'],
      ]);
      expect(escaped, contains(r'b\|c<br>d'));
      expect(
        generateMarkdownTable([
          ['Only'],
          ['a', 'extra'],
        ]),
        contains('| a    | extra |'),
      );
      expect(generateMarkdownTable([]), '');
      expect(generateMarkdownTable([[]]), '');
      expect(
        () => generateMarkdownTable([
          ['A'],
        ], alignment: 'invalid'),
        throwsArgumentError,
      );
    });

    test('parses CSV, TSV, and semicolon tables', () {
      final csv = textToMarkdownTable(
        'Name,Note\nAda,"a,b | c"\nGrace,"line1\nline2"',
      );
      expect(csv.split('\n').length, 4);
      expect(csv, contains(r'a,b \| c'));
      expect(csv, contains('line1<br>line2'));
      final tsv = textToMarkdownTable('Name\tAge\nAda\t30', delimiter: '\t');
      expect(tsv, contains('| Ada  | 30  |'));
      final semicolon = textToMarkdownTable('A;B\n1;2', delimiter: ';');
      expect(semicolon, contains('| 1   | 2   |'));
      expect(textToMarkdownTable('   '), '');
      expect(
        () => textToMarkdownTable('a,"unterminated'),
        throwsFormatException,
      );
    });
  });

  group('Image ASCII Art', () {
    img.Image solidImage(
      int r,
      int g,
      int b, {
      int width = 10,
      int height = 10,
    }) {
      final image = img.Image(width: width, height: height);
      img.fill(image, color: img.ColorRgb8(r, g, b));
      return image;
    }

    test('maps brightness to ramps and respects width and invert', () {
      final black = solidImage(0, 0, 0);
      final blackAscii = imageToAscii(black, width: 10);
      expect(blackAscii.split('\n').length, 5);
      expect(blackAscii, List.filled(5, '@' * 10).join('\n'));
      final blackLines = blackAscii.split('\n');
      expect(blackLines.every((line) => line.length == 10), isTrue);

      final white = solidImage(255, 255, 255);
      final whiteAscii = imageToAscii(white, width: 10);
      expect(whiteAscii, List.filled(5, ' ' * 10).join('\n'));
      expect(
        imageToAscii(white, width: 10, invert: true),
        List.filled(5, '@' * 10).join('\n'),
      );
      expect(
        imageToAscii(black, width: 10, ramp: '10 '),
        List.filled(5, '1' * 10).join('\n'),
      );

      final split = img.Image(width: 10, height: 10);
      for (var y = 0; y < 10; y++) {
        for (var x = 0; x < 10; x++) {
          final value = x < 5 ? 0 : 255;
          split.setPixelRgb(x, y, value, value, value);
        }
      }
      final mixed = imageToAscii(split, width: 10);
      final firstLine = mixed.split('\n').first;
      expect(firstLine.length, 10);
      expect(firstLine.startsWith('@'), isTrue);
      expect(firstLine.endsWith(' '), isTrue);
    });

    test('processes image bytes and validates input', () {
      final bytes = Uint8List.fromList(
        img.encodePng(solidImage(0, 0, 0, width: 4, height: 4)),
      );
      final output = imageBytesToAscii(bytes, width: 4);
      expect(output.split('\n').length, 2);
      expect(output, List.filled(2, '@@@@').join('\n'));
      expect(() => imageBytesToAscii(bytes, width: 0), throwsArgumentError);
      expect(
        () => imageToAscii(solidImage(0, 0, 0), ramp: ''),
        throwsArgumentError,
      );
      expect(
        () => imageBytesToAscii(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('Date Calculator', () {
    test('adds days, months, and years with calendar clamping', () {
      expect(addDays(DateTime.utc(2024, 2, 28), 1), DateTime.utc(2024, 2, 29));
      expect(addDays(DateTime.utc(2023, 12, 31), 1), DateTime.utc(2024, 1, 1));
      expect(addDays(DateTime.utc(2024, 3, 1), -1), DateTime.utc(2024, 2, 29));
      expect(
        addMonths(DateTime.utc(2023, 1, 31), 1),
        DateTime.utc(2023, 2, 28),
      );
      expect(
        addMonths(DateTime.utc(2024, 1, 31), 1),
        DateTime.utc(2024, 2, 29),
      );
      expect(
        addMonths(DateTime.utc(2024, 3, 31), -1),
        DateTime.utc(2024, 2, 29),
      );
      expect(
        addMonths(DateTime.utc(2024, 12, 15), 1),
        DateTime.utc(2025, 1, 15),
      );
      expect(addYears(DateTime.utc(2024, 2, 29), 1), DateTime.utc(2025, 2, 28));
      expect(addYears(DateTime.utc(2024, 2, 29), 4), DateTime.utc(2028, 2, 29));
      expect(daysInMonth(2024, 2), 29);
      expect(daysInMonth(2023, 2), 28);
      expect(daysInMonth(2024, 12), 31);
    });

    test('adds business days and counts weekdays', () {
      expect(
        addBusinessDays(DateTime.utc(2024, 1, 5), 1),
        DateTime.utc(2024, 1, 8),
      );
      expect(
        addBusinessDays(DateTime.utc(2024, 1, 6), 1),
        DateTime.utc(2024, 1, 8),
      );
      expect(
        addBusinessDays(DateTime.utc(2024, 1, 8), -1),
        DateTime.utc(2024, 1, 5),
      );
      expect(
        addBusinessDays(DateTime.utc(2024, 1, 5), 5),
        DateTime.utc(2024, 1, 12),
      );
      expect(
        addBusinessDays(DateTime.utc(2024, 1, 8), 0),
        DateTime.utc(2024, 1, 8),
      );

      expect(
        daysBetween(DateTime.utc(2024, 2, 28), DateTime.utc(2024, 3, 1)),
        2,
      );
      expect(
        daysBetween(DateTime.utc(2024, 3, 1), DateTime.utc(2024, 2, 28)),
        2,
      );
      expect(
        daysBetween(DateTime.utc(2024, 1, 1), DateTime.utc(2024, 1, 1)),
        0,
      );
      expect(
        weekdaysBetween(DateTime.utc(2024, 1, 1), DateTime.utc(2024, 1, 5)),
        5,
      );
      expect(
        weekdaysBetween(DateTime.utc(2024, 1, 5), DateTime.utc(2024, 1, 8)),
        2,
      );
      expect(
        weekdaysBetween(DateTime.utc(2024, 1, 6), DateTime.utc(2024, 1, 7)),
        0,
      );
      expect(
        weekdaysBetween(DateTime.utc(2024, 1, 8), DateTime.utc(2024, 1, 8)),
        1,
      );
      expect(
        weekdaysBetween(DateTime.utc(2024, 1, 8), DateTime.utc(2024, 1, 5)),
        2,
      );
      expect(formatDate(DateTime.utc(2024, 1, 5)), '2024-01-05');
      expect(weekdayName(DateTime.utc(2024, 1, 5)), 'Friday');
    });
  });

  group('JSON Diff', () {
    test('reports added, removed, and changed nested values', () {
      expect(diffJson({'a': 1}, {'a': 1}), isEmpty);
      expect(formatJsonDiff(const []), 'No differences found.');
      expect(diffJson({'a': 1}, {'a': 1.0}), isEmpty);

      final changes = diffJson(
        {
          'a': 1,
          'b': [1, 2],
          'old': true,
        },
        {
          'a': 2,
          'b': [1, 3, 4],
          'c': 'new',
        },
      );
      expect(changes.map((change) => change.type).toList(), [
        JsonChangeType.changed,
        JsonChangeType.changed,
        JsonChangeType.added,
        JsonChangeType.removed,
        JsonChangeType.added,
      ]);
      expect(changes.map((change) => change.path).toList(), [
        r'$.a',
        r'$.b[1]',
        r'$.b[2]',
        r'$.old',
        r'$.c',
      ]);
      expect(
        formatJsonDiff(changes),
        '~ \$.a: 1 → 2\n'
        '~ \$.b[1]: 2 → 3\n'
        '+ \$.b[2]: 4\n'
        '- \$.old: true\n'
        '+ \$.c: "new"',
      );
    });

    test('handles type changes, roots, special keys, and arrays', () {
      final typeChange = diffJson(
        {'a': 1},
        {
          'a': [1],
        },
      );
      expect(typeChange.single.type, JsonChangeType.changed);
      expect(typeChange.single.format(), '~ \$.a: 1 → [1]');

      final special = diffJson({'key name': 1}, {'key name': 2});
      expect(special.single.path, r"$['key name']");

      final rootChange = diffJson(1, 'one');
      expect(rootChange.single.path, r'$');
      expect(rootChange.single.oldValue, 1);
      expect(rootChange.single.newValue, 'one');

      final removedList = diffJson([1, 2, 3], [1]);
      expect(removedList.map((change) => change.path).toList(), [
        r'$[1]',
        r'$[2]',
      ]);
      expect(
        removedList.every((change) => change.type == JsonChangeType.removed),
        isTrue,
      );

      final nested = diffJson(
        {
          'users': [
            {'name': 'Ada', 'role': 'dev'},
            {'name': 'Grace', 'role': 'admin'},
          ],
        },
        {
          'users': [
            {'name': 'Ada', 'role': 'lead'},
            {'name': 'Hopper', 'role': 'admin'},
            {'name': 'Linus', 'role': 'dev'},
          ],
        },
      );
      expect(nested.map((change) => change.path).toList(), [
        r'$.users[0].role',
        r'$.users[1].name',
        r'$.users[2]',
      ]);
    });
  });

  group('JWT Builder', () {
    test('creates the standard HS256 JWT example', () {
      final token = buildJwt(
        payload: {'sub': '1234567890', 'name': 'John Doe', 'iat': 1516239022},
        secret: 'your-256-bit-secret',
      );
      expect(
        token,
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.'
        'eyJzdWIiOiIxMjM0NTY3ODkwIiwibmFtZSI6IkpvaG4gRG9lIiwiaWF0IjoxNTE2MjM5MDIyfQ.'
        'SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c',
      );
    });

    test('signs HS384/HS512 and supports custom headers', () {
      final algorithms = {
        JwtBuilderAlgorithm.hs384: sha384,
        JwtBuilderAlgorithm.hs512: sha512,
      };
      for (final entry in algorithms.entries) {
        final token = buildJwt(
          payload: {
            'role': 'admin',
            'nested': [1, 2],
          },
          secret: 'super-secret',
          algorithm: entry.key,
        );
        final parts = token.split('.');
        expect(parts.length, 3);
        final header =
            jsonDecode(
                  utf8.decode(base64Url.decode(base64Url.normalize(parts[0]))),
                )
                as Map<String, dynamic>;
        expect(header['alg'], entry.key.label);
        expect(header['typ'], 'JWT');
        final payload =
            jsonDecode(
                  utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
                )
                as Map<String, dynamic>;
        expect(payload['role'], 'admin');
        expect(payload['nested'], [1, 2]);
        final expectedSignature = base64Url
            .encode(
              Hmac(
                entry.value,
                utf8.encode('super-secret'),
              ).convert(utf8.encode('${parts[0]}.${parts[1]}')).bytes,
            )
            .replaceAll('=', '');
        expect(parts[2], expectedSignature);
      }

      final custom = buildJwt(
        payload: {'sub': '1'},
        secret: 'secret',
        header: {'kid': 'key-1', 'alg': 'none', 'typ': 'at+jwt'},
      );
      final customHeader =
          jsonDecode(
                utf8.decode(
                  base64Url.decode(base64Url.normalize(custom.split('.')[0])),
                ),
              )
              as Map<String, dynamic>;
      expect(customHeader['kid'], 'key-1');
      expect(customHeader['alg'], 'HS256');
      expect(customHeader['typ'], 'at+jwt');
      expect(
        () => buildJwt(payload: {'a': 1}, secret: ''),
        throwsArgumentError,
      );
    });
  });

  group('Image Placeholder', () {
    int countNonBackground(img.Image image, int r, int g, int b) {
      var count = 0;
      for (var y = 0; y < image.height; y++) {
        for (var x = 0; x < image.width; x++) {
          final pixel = image.getPixel(x, y);
          if (pixel.r.toInt() != r ||
              pixel.g.toInt() != g ||
              pixel.b.toInt() != b) {
            count++;
          }
        }
      }
      return count;
    }

    test('generates sized placeholders with labels', () {
      final image = ImagePlaceholder.generate(
        width: 200,
        height: 120,
        label: 'Hello',
        backgroundRed: 10,
        backgroundGreen: 20,
        backgroundBlue: 30,
        textRed: 255,
        textGreen: 255,
        textBlue: 255,
      );
      expect(image.width, 200);
      expect(image.height, 120);
      final corner = image.getPixel(0, 0);
      expect([corner.r, corner.g, corner.b], [10, 20, 30]);
      expect(countNonBackground(image, 10, 20, 30), greaterThan(0));

      final defaultLabel = ImagePlaceholder.generate(
        width: 120,
        height: 80,
        backgroundRed: 0,
        backgroundGreen: 0,
        backgroundBlue: 0,
      );
      expect(defaultLabel.width, 120);
      expect(countNonBackground(defaultLabel, 0, 0, 0), greaterThan(0));

      final longLabel = ImagePlaceholder.generate(
        width: 80,
        height: 40,
        label: 'A very long placeholder label that should be trimmed',
      );
      expect(longLabel.width, 80);
      expect(countNonBackground(longLabel, 59, 130, 246), greaterThan(0));
    });

    test('encodes PNG/JPG bytes and validates dimensions and colors', () {
      final png = ImagePlaceholder.generateBytes(
        width: 64,
        height: 48,
        label: 'X',
        outputFormat: 'png',
      );
      final decodedPng = img.decodePng(png);
      expect(decodedPng?.width, 64);
      expect(decodedPng?.height, 48);
      final jpg = ImagePlaceholder.generateBytes(
        width: 64,
        height: 48,
        label: 'X',
        outputFormat: 'jpg',
      );
      expect(img.decodeJpg(jpg)?.width, 64);

      expect(
        () => ImagePlaceholder.generate(width: 0, height: 10),
        throwsArgumentError,
      );
      expect(
        () => ImagePlaceholder.generate(width: 10, height: -1),
        throwsArgumentError,
      );
      expect(
        () => ImagePlaceholder.generate(width: 9000, height: 10),
        throwsArgumentError,
      );
      expect(
        () => ImagePlaceholder.generate(width: 10, height: 10, textRed: 300),
        throwsArgumentError,
      );
    });
  });

  group('Markdown TOC Generator', () {
    test('builds nested TOCs, custom slugs, and ignores fences', () {
      const markdown = '''
# Project **Title**

## Installation
### Linux Setup
```md
# Not a heading
```
## Usage
### Examples
## Usage
#### Deep Dive
## [Linked](https://example.com) `code`
''';
      expect(generateMarkdownToc(markdown), '''
- [Project Title](#project-title)
  - [Installation](#installation)
    - [Linux Setup](#linux-setup)
  - [Usage](#usage)
    - [Examples](#examples)
  - [Usage](#usage-1)
    - [Deep Dive](#deep-dive)
  - [Linked code](#linked-code)''');
      expect(
        generateMarkdownToc(markdown, maxLevel: 3),
        isNot(contains('Deep Dive')),
      );
      expect(generateMarkdownToc(markdown, maxLevel: 2, bullet: '*'), '''
* [Project Title](#project-title)
  * [Installation](#installation)
  * [Usage](#usage)
  * [Usage](#usage-1)
  * [Linked code](#linked-code)''');
      expect(
        generateMarkdownToc(
          '## Usage\n## Usage\n## Usage\n',
          minLevel: 2,
          maxLevel: 2,
        ),
        '''
- [Usage](#usage)
- [Usage](#usage-1)
- [Usage](#usage-2)''',
      );
      expect(generateMarkdownToc('# !!!\n# ???\n## Closing heading ##'), '''
- [!!!](#section)
- [???](#section-1)
  - [Closing heading](#closing-heading)''');
      expect(generateMarkdownToc('Just text\n\nNo headings'), '');
      expect(
        () => generateMarkdownToc('# H', minLevel: 4, maxLevel: 2),
        throwsArgumentError,
      );
    });

    test('strips inline Markdown and creates heading slugs', () {
      expect(
        stripInlineMarkdown('**Bold** [Link](url) `code` <b>tag</b>'),
        'Bold Link code tag',
      );
      expect(markdownHeadingSlug('Hello, **World**!'), 'hello-world');
      expect(markdownHeadingSlug('  Multiple   Spaces  '), 'multiple-spaces');
      expect(markdownHeadingSlug('snake_case and-dash'), 'snake_case-and-dash');
      expect(generateMarkdownToc('# **Bold** Heading\n## `Code` Section'), '''
- [Bold Heading](#bold-heading)
  - [Code Section](#code-section)''');
    });
  });

  group('Word Frequency Analyzer', () {
    test('counts words, filters stop words, and computes percentages', () {
      final result = analyzeWordFrequency(
        'The cat and the hat. The cat sat!',
        minLength: 2,
        stopWords: const {'the', 'and'},
      );
      expect(result.totalWords, 4);
      expect(result.uniqueWords, 3);
      expect(result.entries.map((entry) => entry.word).toList(), [
        'cat',
        'hat',
        'sat',
      ]);
      expect(result.entries.map((entry) => entry.count).toList(), [2, 1, 1]);
      expect(result.entries.first.percentage, 50);
      expect(result.entries[1].percentage, 25);
      expect(result.asText(), 'cat: 2 (50.0%)\nhat: 1 (25.0%)\nsat: 1 (25.0%)');
    });

    test(
      'supports case sensitivity, minimum length, limits, and empty text',
      () {
        final insensitive = analyzeWordFrequency('Go go GO');
        expect(insensitive.totalWords, 3);
        expect(insensitive.uniqueWords, 1);
        expect(insensitive.entries.single.word, 'go');
        expect(insensitive.entries.single.count, 3);

        final sensitive = analyzeWordFrequency('Go go GO', caseSensitive: true);
        expect(sensitive.totalWords, 3);
        expect(sensitive.uniqueWords, 3);
        expect(sensitive.entries.map((entry) => entry.word).toList(), [
          'GO',
          'Go',
          'go',
        ]);

        final minLength = analyzeWordFrequency('a to cat', minLength: 2);
        expect(minLength.entries.map((entry) => entry.word), ['cat', 'to']);
        final minLength3 = analyzeWordFrequency('a to cat', minLength: 3);
        expect(minLength3.entries.map((entry) => entry.word), ['cat']);

        final allStopped = analyzeWordFrequency(
          'Cat cat CAT',
          stopWords: const {'cat'},
        );
        expect(allStopped.totalWords, 0);
        expect(allStopped.uniqueWords, 0);
        expect(allStopped.entries, isEmpty);

        final limited = analyzeWordFrequency('b b a a c', limit: 2);
        expect(limited.totalWords, 5);
        expect(limited.uniqueWords, 3);
        expect(limited.entries.map((entry) => entry.word), ['a', 'b']);
        expect(limited.entries.map((entry) => entry.count), [2, 2]);

        expect(analyzeWordFrequency('   ...  ').entries, isEmpty);
        expect(analyzeWordFrequency('don\'t cat').entries.map((e) => e.word), [
          'cat',
          "don't",
        ]);
        expect(
          () => analyzeWordFrequency('text', minLength: 0),
          throwsArgumentError,
        );
      },
    );
  });

  group('URL Encoder/Decoder', () {
    test('encodes and decodes components, query strings, and full URIs', () {
      const text = 'hello world & a/b?c=1';
      const encoded = 'hello%20world%20%26%20a%2Fb%3Fc%3D1';
      expect(urlEncodeText(text), encoded);
      expect(urlDecodeText(encoded), text);
      expect(urlEncodeText(''), '');
      expect(urlDecodeText(''), '');

      expect(urlEncodeText('a b&c=d', mode: UrlCodecMode.query), 'a+b%26c%3Dd');
      expect(urlDecodeText('a+b%26c%3Dd', mode: UrlCodecMode.query), 'a b&c=d');

      expect(
        urlEncodeText(
          'https://example.com/a b?q=x y',
          mode: UrlCodecMode.fullUri,
        ),
        'https://example.com/a%20b?q=x%20y',
      );
      expect(
        urlDecodeText(
          'https://example.com/a%20b?q=x%20y',
          mode: UrlCodecMode.fullUri,
        ),
        'https://example.com/a b?q=x y',
      );
      expect(urlEncodeText('café'), 'caf%C3%A9');
      expect(urlDecodeText('caf%C3%A9'), 'café');
      expect(() => urlDecodeText('%ZZ'), throwsFormatException);
    });
  });

  group('IPv4 Subnet Calculator', () {
    test('calculates private class C network details', () {
      final result = calculateIpv4Subnet('192.168.1.10/24');
      expect(result.cidr, '192.168.1.10/24');
      expect(result.prefix, 24);
      expect(result.networkAddress, '192.168.1.0');
      expect(result.broadcastAddress, '192.168.1.255');
      expect(result.subnetMask, '255.255.255.0');
      expect(result.wildcardMask, '0.0.0.255');
      expect(result.firstUsable, '192.168.1.1');
      expect(result.lastUsable, '192.168.1.254');
      expect(result.usableRange, '192.168.1.1 – 192.168.1.254');
      expect(result.totalAddresses, 256);
      expect(result.usableHosts, 254);
      expect(result.ipClass, 'C');
      expect(result.scope, 'Private (RFC 1918)');
      expect(result.isPrivate, isTrue);
      expect(result.binaryIp, '11000000.10101000.00000001.00001010');
      expect(result.binaryMask, '11111111.11111111.11111111.00000000');
      expect(result.summary(), contains('Network address: 192.168.1.0'));
      expect(result.summary(), contains('Usable hosts: 254'));
    });

    test('handles class A/B, /31, /32, /0, and address scopes', () {
      final classA = calculateIpv4Subnet('10.20.30.40/8');
      expect(classA.networkAddress, '10.0.0.0');
      expect(classA.broadcastAddress, '10.255.255.255');
      expect(classA.totalAddresses, 16777216);
      expect(classA.usableHosts, 16777214);
      expect(classA.ipClass, 'A');
      expect(classA.isPrivate, isTrue);

      final classB = calculateIpv4Subnet('172.16.5.4/12');
      expect(classB.networkAddress, '172.16.0.0');
      expect(classB.broadcastAddress, '172.31.255.255');
      expect(classB.subnetMask, '255.240.0.0');
      expect(classB.wildcardMask, '0.15.255.255');
      expect(classB.usableHosts, 1048574);
      expect(classB.ipClass, 'B');
      expect(classB.scope, 'Private (RFC 1918)');

      final pointToPoint = calculateIpv4Subnet('192.168.1.1/31');
      expect(pointToPoint.networkAddress, '192.168.1.0');
      expect(pointToPoint.broadcastAddress, '192.168.1.1');
      expect(pointToPoint.firstUsable, '192.168.1.0');
      expect(pointToPoint.lastUsable, '192.168.1.1');
      expect(pointToPoint.totalAddresses, 2);
      expect(pointToPoint.usableHosts, 2);

      final host = calculateIpv4Subnet('192.168.1.5/32');
      expect(host.firstUsable, '192.168.1.5');
      expect(host.lastUsable, '192.168.1.5');
      expect(host.totalAddresses, 1);
      expect(host.usableHosts, 1);

      final all = calculateIpv4Subnet('0.0.0.0/0');
      expect(all.subnetMask, '0.0.0.0');
      expect(all.wildcardMask, '255.255.255.255');
      expect(all.totalAddresses, 4294967296);
      expect(all.usableHosts, 4294967294);

      expect(calculateIpv4Subnet('127.0.0.1/8').scope, contains('Loopback'));
      expect(
        calculateIpv4Subnet('169.254.1.2/16').scope,
        contains('Link-local'),
      );
      expect(calculateIpv4Subnet('224.0.0.1/24').scope, contains('Multicast'));
      expect(calculateIpv4Subnet('8.8.8.8').networkAddress, '8.8.8.0');
      expect(calculateIpv4Subnet('8.8.8.8/24').scope, 'Public');
      expect(calculateIpv4Subnet('8.8.8.8/24').isPrivate, isFalse);
    });

    test('rejects invalid IPv4 addresses and prefixes', () {
      for (final input in [
        '',
        '999.1.1.1/24',
        '1.2.3/24',
        '1.2.3.4.5/24',
        '01.2.3.4/24',
        '1.2.3.4/33',
        '1.2.3.4/-1',
        '1.2.3.4/abc',
        '1.2.3.4/24/1',
        'a.b.c.d/24',
      ]) {
        expect(
          () => calculateIpv4Subnet(input),
          throwsFormatException,
          reason: input,
        );
      }
    });
  });

  group('HTML to Markdown', () {
    test('converts headings, formatting, links, images, and entities', () {
      expect(
        htmlToMarkdown(
          '<h1>Title</h1><p>Hello <strong>world</strong> and '
          '<em>friends</em>.</p>',
        ),
        '# Title\n\nHello **world** and *friends*.',
      );
      expect(
        htmlToMarkdown(
          '<p>Visit <a href="https://example.com?a=1&amp;b=2" '
          'title="Example">Example</a> or <img src="a.png" alt="Logo">. '
          'Use <code>a &lt; b</code>.</p>',
        ),
        'Visit [Example](https://example.com?a=1&b=2 "Example") or '
        '![Logo](a.png). Use `a < b`.',
      );
      expect(
        htmlToMarkdown(
          '<p><strong>Bold</strong> <del>old</del> <code>`tick`</code></p>',
        ),
        '**Bold** ~~old~~ `` `tick` ``',
      );
      expect(htmlToMarkdown('<hr><p>After rule</p>'), '---\n\nAfter rule');
    });

    test('converts lists, blockquotes, code blocks, and tables', () {
      expect(
        htmlToMarkdown(
          '<ul><li>One</li><li>Two<ul><li>Nested</li></ul></li></ul>',
        ),
        '- One\n- Two\n  - Nested',
      );
      expect(
        htmlToMarkdown('<ol><li>First</li><li>Second</li></ol>'),
        '1. First\n2. Second',
      );
      expect(
        htmlToMarkdown('<blockquote><p>Quoted <b>text</b></p></blockquote>'),
        '> Quoted **text**',
      );
      expect(
        htmlToMarkdown(
          '<pre><code class="language-dart">final x = 1;\nprint(x);</code></pre>',
        ),
        '```dart\nfinal x = 1;\nprint(x);\n```',
      );
      expect(
        htmlToMarkdown('<pre>plain\n  indented</pre>'),
        '```\nplain\n  indented\n```',
      );
      expect(
        htmlToMarkdown(
          '<table><thead><tr><th>Name</th><th>Age</th></tr></thead>'
          '<tbody><tr><td>Ada</td><td>30</td></tr>'
          '<tr><td>Grace | Hopper</td><td>85</td></tr></tbody></table>',
        ),
        '| Name | Age |\n| --- | --- |\n| Ada | 30 |\n'
        r'| Grace \| Hopper | 85 |',
      );
    });

    test('skips non-content blocks and tolerates common HTML documents', () {
      expect(
        htmlToMarkdown(
          '<html><head><title>Ignored</title><style>p { color: red; }</style>'
          '</head><body><p>Body</p><script>alert(1)</script></body></html>',
        ),
        'Body',
      );
      expect(
        htmlToMarkdown('<div><p>First</p><p>Second</p></div>'),
        'First\n\nSecond',
      );
      expect(htmlToMarkdown('<p>Hello <b>world'), 'Hello **world**');
      expect(htmlToMarkdown('   '), '');
      expect(htmlToMarkdown('<p></p><div> </div>'), '');
    });
  });

  group('Image Palette Extractor', () {
    img.Image twoColorImage({int width = 40, int height = 20}) {
      final image = img.Image(width: width, height: height);
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          if (x < (width * 3) ~/ 4) {
            image.setPixelRgb(x, y, 255, 0, 0);
          } else {
            image.setPixelRgb(x, y, 0, 0, 255);
          }
        }
      }
      return image;
    }

    test('extracts dominant colors with percentages and export formats', () {
      final result = ImagePalette.extract(twoColorImage(), colorCount: 2);
      expect(result.sampledPixels, 800);
      expect(result.colors, hasLength(2));
      expect(result.colors[0].hex, '#FF0000');
      expect(result.colors[0].rgb, 'rgb(255, 0, 0)');
      expect(result.colors[0].count, 600);
      expect(result.colors[0].percentage, 75);
      expect(result.colors[1].hex, '#0000FF');
      expect(result.colors[1].count, 200);
      expect(result.colors[1].percentage, 25);

      expect(
        result.toCss(),
        ':root {\n  --color-1: #FF0000;\n  --color-2: #0000FF;\n}',
      );
      final decoded = jsonDecode(result.toJson()) as List;
      expect(decoded, hasLength(2));
      expect((decoded.first as Map)['hex'], '#FF0000');
      expect((decoded.first as Map)['rgb'], [255, 0, 0]);
      expect((decoded.first as Map)['percentage'], 75);
      expect(
        result.toCsv(),
        startsWith('hex,r,g,b,percentage\n#FF0000,255,0,0,75.00'),
      );
      expect(result.export('json'), result.toJson());
      expect(result.export('csv'), result.toCsv());
      expect(result.export('other'), result.toCss());

      final single = ImagePalette.extract(twoColorImage(), colorCount: 1);
      expect(single.colors, hasLength(1));
      expect(single.colors.single.hex, '#FF0000');
      final capped = ImagePalette.extract(twoColorImage(), colorCount: 6);
      expect(capped.colors, hasLength(2));
    });

    test('ignores transparent pixels and handles bytes and validation', () {
      final transparent = img.Image(width: 4, height: 2, numChannels: 4);
      img.fill(transparent, color: img.ColorRgba8(0, 0, 0, 0));
      transparent.setPixelRgba(0, 0, 255, 0, 0, 255);
      final result = ImagePalette.extract(transparent, colorCount: 4);
      expect(result.sampledPixels, 1);
      expect(result.colors.single.hex, '#FF0000');
      expect(result.colors.single.percentage, 100);

      final bytes = Uint8List.fromList(img.encodePng(twoColorImage()));
      final fromBytes = ImagePalette.extractBytes(bytes, colorCount: 2);
      expect(fromBytes.colors.first.hex, '#FF0000');
      expect(fromBytes.sampledPixels, 800);
      expect(
        () => ImagePalette.extractBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImagePalette.extract(twoColorImage(), colorCount: 0),
        throwsArgumentError,
      );
      expect(
        () => ImagePalette.extract(twoColorImage(), colorCount: 33),
        throwsArgumentError,
      );
      expect(
        () => ImagePalette.extract(twoColorImage(), maxSampleDimension: 0),
        throwsArgumentError,
      );
    });
  });

  group('JSON Lines Converter', () {
    test('converts JSON arrays to NDJSON and back', () {
      expect(
        jsonArrayToNdjson('[{"a":1},{"b":[1,2]}]'),
        '{"a":1}\n{"b":[1,2]}',
      );
      expect(jsonArrayToNdjson('[1,"two",true,null]'), '1\n"two"\ntrue\nnull');
      expect(jsonArrayToNdjson('[]'), '');
      expect(jsonArrayToNdjson('   '), '');
      expect(() => jsonArrayToNdjson('{"a":1}'), throwsFormatException);
      expect(() => jsonArrayToNdjson('not json'), throwsFormatException);

      final pretty = ndjsonToJsonArray('{"a":1}\n\n{"b":2}\n');
      expect(jsonDecode(pretty), [
        {'a': 1},
        {'b': 2},
      ]);
      expect(pretty, contains('\n  {'));
      expect(
        ndjsonToJsonArray('{"a":1}\n{"b":2}', pretty: false),
        '[{"a":1},{"b":2}]',
      );
      expect(
        ndjsonToJsonArray('1\n"two"\ntrue\nnull', pretty: false),
        '[1,"two",true,null]',
      );
      expect(ndjsonToJsonArray('   '), '');
      expect(
        () => ndjsonToJsonArray('{"a":1}\nnot json\n'),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('line 2'),
          ),
        ),
      );
    });
  });

  group('String Escaper', () {
    test('escapes and unescapes JSON and JavaScript strings', () {
      const raw = 'He said "hi"\nnext line\\end';
      final escaped = escapeStringFor(raw, StringEscapeMode.json);
      expect(escaped, r'"He said \"hi\"\nnext line\\end"');
      expect(unescapeStringFor(escaped, StringEscapeMode.json), raw);
      expect(
        unescapeStringFor(r'He\nsaid\u0021', StringEscapeMode.javascript),
        'He\nsaid!',
      );
      expect(escapeStringFor('a\nb', StringEscapeMode.javascript), r'"a\nb"');
      expect(
        () => unescapeStringFor(r'"bad \x"', StringEscapeMode.json),
        throwsFormatException,
      );
      expect(
        () => unescapeStringFor('trailing\\', StringEscapeMode.json),
        throwsFormatException,
      );
      expect(
        () => unescapeStringFor(r'\u12', StringEscapeMode.json),
        throwsFormatException,
      );
    });

    test('escapes and unescapes SQL, XML, and CSV strings', () {
      const sqlRaw = "O'Brien";
      final sqlEscaped = escapeStringFor(sqlRaw, StringEscapeMode.sql);
      expect(sqlEscaped, "'O''Brien'");
      expect(unescapeStringFor(sqlEscaped, StringEscapeMode.sql), sqlRaw);
      expect(
        unescapeStringFor("It''s fine", StringEscapeMode.sql),
        "It's fine",
      );

      const xmlRaw = '<a & "b"> \'c\'';
      final xmlEscaped = escapeStringFor(xmlRaw, StringEscapeMode.xml);
      expect(xmlEscaped, '&lt;a &amp; &quot;b&quot;&gt; &apos;c&apos;');
      expect(unescapeStringFor(xmlEscaped, StringEscapeMode.xml), xmlRaw);
      expect(
        unescapeStringFor('&#65;&#x42;&amp;', StringEscapeMode.xml),
        'AB&',
      );

      expect(escapeStringFor('a,b', StringEscapeMode.csv), '"a,b"');
      expect(
        escapeStringFor('He said "hi"', StringEscapeMode.csv),
        '"He said ""hi"""',
      );
      expect(
        escapeStringFor('line\nbreak', StringEscapeMode.csv),
        '"line\nbreak"',
      );
      expect(escapeStringFor('plain', StringEscapeMode.csv), 'plain');
      expect(unescapeStringFor('"a,b"', StringEscapeMode.csv), 'a,b');
      expect(
        unescapeStringFor('"He said ""hi"""', StringEscapeMode.csv),
        'He said "hi"',
      );
      expect(unescapeStringFor('plain', StringEscapeMode.csv), 'plain');
    });
  });

  group('Image Stitcher', () {
    img.Image solidImage(int width, int height, int r, int g, int b) {
      final image = img.Image(width: width, height: height);
      img.fill(image, color: img.ColorRgb8(r, g, b));
      return image;
    }

    void expectRgb(img.Image image, int x, int y, List<int> rgb) {
      final pixel = image.getPixel(x, y);
      expect([pixel.r.toInt(), pixel.g.toInt(), pixel.b.toInt()], rgb);
    }

    test('stitches images vertically and horizontally with spacing', () {
      final red = solidImage(2, 2, 255, 0, 0);
      final blue = solidImage(3, 4, 0, 0, 255);
      final vertical = ImageStitcher.stitch(
        [red, blue],
        axis: StitchAxis.vertical,
        spacing: 2,
        alignment: StitchAlignment.center,
      );
      expect(vertical.width, 3);
      expect(vertical.height, 8);
      expectRgb(vertical, 0, 0, [255, 0, 0]);
      expectRgb(vertical, 2, 0, [255, 255, 255]);
      expectRgb(vertical, 0, 2, [255, 255, 255]);
      expectRgb(vertical, 2, 3, [255, 255, 255]);
      expectRgb(vertical, 2, 7, [0, 0, 255]);

      final start = ImageStitcher.stitch([
        red,
        blue,
      ], alignment: StitchAlignment.start);
      expectRgb(start, 0, 0, [255, 0, 0]);
      final end = ImageStitcher.stitch([
        red,
        blue,
      ], alignment: StitchAlignment.end);
      expectRgb(end, 0, 0, [255, 255, 255]);
      expectRgb(end, 2, 0, [255, 0, 0]);

      final green = solidImage(2, 2, 0, 255, 0);
      final yellow = solidImage(4, 4, 255, 255, 0);
      final horizontal = ImageStitcher.stitch(
        [green, yellow],
        axis: StitchAxis.horizontal,
        spacing: 1,
        red: 10,
        green: 20,
        blue: 30,
        alignment: StitchAlignment.center,
      );
      expect(horizontal.width, 7);
      expect(horizontal.height, 4);
      expectRgb(horizontal, 0, 0, [10, 20, 30]);
      expectRgb(horizontal, 0, 1, [0, 255, 0]);
      expectRgb(horizontal, 2, 0, [10, 20, 30]);
      expectRgb(horizontal, 3, 0, [255, 255, 0]);
      expectRgb(horizontal, 6, 3, [255, 255, 0]);

      final horizontalEnd = ImageStitcher.stitch(
        [green, yellow],
        axis: StitchAxis.horizontal,
        spacing: 1,
        red: 10,
        green: 20,
        blue: 30,
        alignment: StitchAlignment.end,
      );
      expectRgb(horizontalEnd, 0, 0, [10, 20, 30]);
      expectRgb(horizontalEnd, 0, 2, [0, 255, 0]);
    });

    test('processes bytes and validates inputs', () {
      final redBytes = Uint8List.fromList(
        img.encodePng(solidImage(2, 2, 255, 0, 0)),
      );
      final blueBytes = Uint8List.fromList(
        img.encodePng(solidImage(3, 4, 0, 0, 255)),
      );
      final png = ImageStitcher.stitchBytes(
        [redBytes, blueBytes],
        axis: StitchAxis.vertical,
        spacing: 1,
        red: 0,
        green: 0,
        blue: 0,
        outputFormat: 'png',
      );
      final decodedPng = img.decodePng(png)!;
      expect(decodedPng.width, 3);
      expect(decodedPng.height, 7);
      expectRgb(decodedPng, 0, 2, [0, 0, 0]);
      final jpg = ImageStitcher.stitchBytes([
        redBytes,
        blueBytes,
      ], outputFormat: 'jpg');
      expect(img.decodeJpg(jpg)?.width, 3);

      expect(() => ImageStitcher.stitch([]), throwsArgumentError);
      expect(
        () => ImageStitcher.stitch([solidImage(1, 1, 0, 0, 0)], spacing: -1),
        throwsArgumentError,
      );
      expect(
        () => ImageStitcher.stitch([solidImage(1, 1, 0, 0, 0)], red: 300),
        throwsArgumentError,
      );
      expect(
        () => ImageStitcher.stitch([
          solidImage(9000, 1, 0, 0, 0),
          solidImage(9000, 1, 0, 0, 0),
        ], axis: StitchAxis.horizontal),
        throwsArgumentError,
      );
      expect(
        () => ImageStitcher.stitchBytes([
          Uint8List.fromList([1, 2, 3]),
        ]),
        throwsFormatException,
      );
    });
  });

  group('Passphrase Generator', () {
    test('uses a unique built-in word list and supports options', () {
      expect(passphraseWordList.length, greaterThanOrEqualTo(128));
      expect(passphraseWordList.toSet().length, passphraseWordList.length);
      expect(
        passphraseWordList.every((word) => RegExp(r'^[a-z]+$').hasMatch(word)),
        isTrue,
      );
      final defaultPassphrase = generatePassphrase();
      final defaultParts = defaultPassphrase.split('-');
      expect(defaultParts, hasLength(5));
      expect(defaultParts.every(passphraseWordList.contains), isTrue);

      final custom = generatePassphrase(
        wordList: const ['alpha', 'beta', 'gamma'],
        wordCount: 3,
        separator: '.',
        random: math.Random(7),
      );
      final customParts = custom.split('.');
      expect(customParts, hasLength(3));
      expect(
        customParts.every(const ['alpha', 'beta', 'gamma'].contains),
        isTrue,
      );

      final capitalized = generatePassphrase(
        wordList: const ['alpha', 'beta'],
        wordCount: 2,
        separator: ' ',
        capitalize: true,
        includeNumber: true,
        random: math.Random(42),
      );
      final parts = capitalized.split(' ');
      expect(parts, hasLength(3));
      expect(parts[0][0], parts[0][0].toUpperCase());
      expect(parts[1][0], parts[1][0].toUpperCase());
      expect(parts[0].toLowerCase(), isIn(['alpha', 'beta']));
      expect(parts[1].toLowerCase(), isIn(['alpha', 'beta']));
      expect(RegExp(r'^\d{2}$').hasMatch(parts[2]), isTrue);

      final deterministicA = generatePassphrase(
        wordCount: 4,
        random: math.Random(99),
      );
      final deterministicB = generatePassphrase(
        wordCount: 4,
        random: math.Random(99),
      );
      expect(deterministicA, deterministicB);
    });

    test('calculates entropy and validates parameters', () {
      expect(passphraseEntropyBits(wordCount: 4, wordListSize: 16), 16);
      expect(
        passphraseEntropyBits(
          wordCount: 4,
          wordListSize: 16,
          includeNumber: true,
        ),
        closeTo(16 + math.log(100) / math.ln2, 0.0001),
      );
      expect(passphraseStrengthLabel(49.9), 'Weak');
      expect(passphraseStrengthLabel(50), 'Fair');
      expect(passphraseStrengthLabel(69.9), 'Fair');
      expect(passphraseStrengthLabel(70), 'Strong');
      expect(passphraseStrengthLabel(89.9), 'Strong');
      expect(passphraseStrengthLabel(90), 'Very strong');

      expect(() => generatePassphrase(wordCount: 0), throwsArgumentError);
      expect(() => generatePassphrase(wordCount: 21), throwsArgumentError);
      expect(() => generatePassphrase(wordList: const []), throwsArgumentError);
      expect(() => passphraseEntropyBits(wordListSize: 1), throwsArgumentError);
    });
  });

  group('Base85 Encoder/Decoder', () {
    test('encodes and decodes Ascii85 values and wrappers', () {
      expect(ascii85Encode([]), '');
      expect(ascii85Encode(utf8.encode('Hello')), '87cURDZ');
      expect(utf8.decode(ascii85Decode('87cURDZ')), 'Hello');
      expect(ascii85Decode(''), isEmpty);
      expect(ascii85Encode([0, 0, 0, 0, ...utf8.encode('Hello')]), 'z87cURDZ');
      expect(ascii85Decode('z'), [0, 0, 0, 0]);
      expect(ascii85Decode('z87cURDZ'), [0, 0, 0, 0, ...utf8.encode('Hello')]);
      expect(utf8.decode(ascii85Decode('<~87cURDZ~>')), 'Hello');
      expect(utf8.decode(ascii85Decode(' 87cU RDZ \n')), 'Hello');

      final sample = <int>[
        0,
        1,
        2,
        255,
        254,
        0,
        0,
        0,
        0,
        83,
        84,
        85,
        86,
        87,
        0,
        0,
        0,
        1,
      ];
      expect(ascii85Decode(ascii85Encode(sample)), sample);

      expect(() => ascii85Decode('v'), throwsFormatException);
      expect(() => ascii85Decode('!'), throwsFormatException);
      expect(() => ascii85Decode('!z'), throwsFormatException);
      expect(() => ascii85Decode('<~abc'), throwsFormatException);
      expect(() => ascii85Decode('abc~>'), throwsFormatException);
      expect(() => ascii85Decode('uuuuu'), throwsFormatException);
    });

    test('encodes and decodes RFC 1924 / Z85 values', () {
      final vector = [0x86, 0x4F, 0xD2, 0x6F, 0xB5, 0x59, 0xF7, 0x5B];
      expect(z85Encode(vector), 'HelloWorld');
      expect(z85Decode('HelloWorld'), vector);
      expect(z85Encode([]), '');
      expect(z85Decode(''), isEmpty);

      final textBytes = utf8.encode('Test');
      expect(utf8.decode(z85Decode(z85Encode(textBytes))), 'Test');
      expect(z85Decode('HelloWorld 12345'.split(' ').first), vector);
      expect(z85Encode(const [0, 0, 0, 0]), '00000');
      expect(z85Decode('00000'), [0, 0, 0, 0]);

      expect(() => z85Encode(utf8.encode('abc')), throwsFormatException);
      expect(() => z85Decode('abcd'), throwsFormatException);
      expect(() => z85Decode('~~~~~'), throwsFormatException);
      expect(() => z85Decode('#####'), throwsFormatException);
    });
  });

  group('HTTP Status Codes', () {
    test('looks up and filters status codes', () {
      expect(httpStatusCodes.length, greaterThanOrEqualTo(60));
      final ok = lookupHttpStatus(200);
      expect(ok?.name, 'OK');
      expect(ok?.statusClass, 2);
      expect(lookupHttpStatus(404)?.name, 'Not Found');
      expect(lookupHttpStatus(418)?.name, contains('teapot'));
      expect(lookupHttpStatus(999), isNull);

      final all = filterHttpStatuses('');
      expect(all.length, httpStatusCodes.length);
      final notFound = filterHttpStatuses('not found');
      expect(notFound.map((status) => status.code), contains(404));
      final redirects = filterHttpStatuses('redirect');
      expect(redirects.map((status) => status.code), containsAll([307, 308]));
      final class5 = filterHttpStatuses('', statusClass: 5);
      expect(class5, isNotEmpty);
      expect(class5.every((status) => status.statusClass == 5), isTrue);
      final tooMany = filterHttpStatuses('too', statusClass: 4);
      expect(tooMany.map((status) => status.code), contains(429));
      expect(filterHttpStatuses('zzzz-no-match'), isEmpty);
    });
  });

  group('Cron Expression Builder', () {
    test('builds expressions from fields and presets', () {
      expect(
        buildCronExpression(
          minute: ' */15 ',
          hour: '*',
          dayOfMonth: '*',
          month: '*',
          dayOfWeek: '*',
        ),
        '*/15 * * * *',
      );
      expect(
        buildCronExpression(
          minute: '0',
          hour: '9',
          dayOfMonth: '*',
          month: '*',
          dayOfWeek: '1-5',
        ),
        '0 9 * * 1-5',
      );
      expect(() => buildCronExpression(minute: ''), throwsArgumentError);
      expect(() => buildCronExpression(month: '1 2'), throwsArgumentError);
      expect(cronPresets.length, greaterThanOrEqualTo(9));
      final weekday = cronPresets.firstWhere(
        (preset) => preset.label == 'Every weekday at 09:00',
      );
      expect(weekday.expression, '0 9 * * 1-5');
      expect(
        cronPresets.every((preset) => preset.expression.split(' ').length == 5),
        isTrue,
      );
    });

    test('describes common cron schedules', () {
      expect(describeCronExpression('* * * * *'), 'Every minute');
      expect(describeCronExpression('*/5 * * * *'), 'Every 5 minutes');
      expect(describeCronExpression('0 * * * *'), 'Every hour');
      expect(
        describeCronExpression('15 * * * *'),
        'At minute 15 of every hour',
      );
      expect(describeCronExpression('0 0 * * *'), 'Every day at 00:00');
      expect(
        describeCronExpression('0 9 * * 1-5'),
        'At 09:00, Monday through Friday',
      );
      expect(describeCronExpression('30 8 * * 1'), 'At 08:30 every Monday');
      expect(
        describeCronExpression('0 12 15 * *'),
        'On day 15 of every month at 12:00',
      );
      expect(describeCronExpression('0 0 1 1 *'), 'On January 1 at 00:00');
      expect(
        describeCronExpression('5 4 * * 2,4'),
        'Custom schedule: 5 4 * * 2,4',
      );
      expect(describeCronExpression('bad'), 'Custom schedule: bad');
    });
  });

  group('Image Histogram', () {
    img.Image colorImage() {
      final image = img.Image(width: 2, height: 2);
      image.setPixelRgb(0, 0, 0, 0, 0);
      image.setPixelRgb(1, 0, 255, 255, 255);
      image.setPixelRgb(0, 1, 255, 0, 0);
      image.setPixelRgb(1, 1, 0, 0, 255);
      return image;
    }

    test('computes RGB and luminance histograms and statistics', () {
      final result = ImageHistogram.analyze(colorImage());
      expect(result.totalPixels, 4);
      expect(result.sampledWidth, 2);
      expect(result.sampledHeight, 2);
      expect(result.red.counts[0], 2);
      expect(result.red.counts[255], 2);
      expect(result.red.minValue, 0);
      expect(result.red.maxValue, 255);
      expect(result.red.mean, 127.5);
      expect(result.green.counts[0], 3);
      expect(result.green.counts[255], 1);
      expect(result.green.minValue, 0);
      expect(result.green.maxValue, 255);
      expect(result.green.mean, 63.75);
      expect(result.blue.counts[0], 2);
      expect(result.blue.counts[255], 2);
      expect(result.blue.mean, 127.5);
      expect(result.luminance.counts[0], 1);
      expect(result.luminance.counts[29], 1);
      expect(result.luminance.counts[76], 1);
      expect(result.luminance.counts[255], 1);
      expect(result.luminance.mean, 90);
      expect(result.red.counts.reduce((a, b) => a + b), 4);
      expect(result.green.counts.reduce((a, b) => a + b), 4);
      expect(result.blue.counts.reduce((a, b) => a + b), 4);
      expect(result.luminance.counts.reduce((a, b) => a + b), 4);
      expect(result.red.blackRatio(4), 0.5);
      expect(result.red.whiteRatio(4), 0.5);
      expect(result.red.peakCount, 2);
    });

    test('handles black, transparent, sampled, and invalid images', () {
      final black = img.Image(width: 2, height: 1);
      img.fill(black, color: img.ColorRgb8(0, 0, 0));
      final blackResult = ImageHistogram.analyze(black);
      expect(blackResult.totalPixels, 2);
      expect(blackResult.red.counts[0], 2);
      expect(blackResult.red.mean, 0);
      expect(blackResult.red.minValue, 0);
      expect(blackResult.red.maxValue, 0);
      expect(blackResult.luminance.counts[0], 2);

      final transparent = img.Image(width: 2, height: 1, numChannels: 4);
      img.fill(transparent, color: img.ColorRgba8(0, 0, 0, 0));
      transparent.setPixelRgba(0, 0, 255, 0, 0, 255);
      final transparentResult = ImageHistogram.analyze(transparent);
      expect(transparentResult.totalPixels, 1);
      expect(transparentResult.red.counts[255], 1);

      final large = img.Image(width: 300, height: 100);
      img.fill(large, color: img.ColorRgb8(255, 255, 255));
      final sampled = ImageHistogram.analyze(large, maxSampleDimension: 100);
      expect(sampled.sampledWidth, 100);
      expect(sampled.sampledHeight, 33);
      expect(sampled.totalPixels, 3300);
      expect(sampled.red.counts[255], 3300);

      final bytes = Uint8List.fromList(img.encodePng(colorImage()));
      expect(ImageHistogram.analyzeBytes(bytes).totalPixels, 4);
      expect(
        () => ImageHistogram.analyzeBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageHistogram.analyze(colorImage(), maxSampleDimension: 0),
        throwsArgumentError,
      );
    });
  });

  group('JSON Schema Generator', () {
    test('infers objects, arrays, required keys, and formats', () {
      final schema = generateJsonSchema({
        'name': 'Ada',
        'email': 'ada@example.com',
        'website': 'https://example.com/a',
        'id': '123e4567-e89b-12d3-a456-426614174000',
        'ip': '192.168.1.1',
        'birthday': '1990-01-02',
        'created': '2024-01-02T03:04:05Z',
        'age': 36,
        'score': 9.5,
        'active': true,
        'nothing': null,
        'tags': ['a', 'b'],
        'empty': <dynamic>[],
        'items': [
          {'id': 1, 'label': 'one'},
          {'id': 2, 'label': 'two', 'extra': true},
        ],
      }, title: 'User');

      expect(schema[r'$schema'], 'http://json-schema.org/draft-07/schema#');
      expect(schema['title'], 'User');
      expect(schema['type'], 'object');
      final properties = schema['properties'] as Map<String, dynamic>;
      expect((properties['name'] as Map)['type'], 'string');
      expect((properties['name'] as Map)['format'], isNull);
      expect((properties['email'] as Map)['format'], 'email');
      expect((properties['website'] as Map)['format'], 'uri');
      expect((properties['id'] as Map)['format'], 'uuid');
      expect((properties['ip'] as Map)['format'], 'ipv4');
      expect((properties['birthday'] as Map)['format'], 'date');
      expect((properties['created'] as Map)['format'], 'date-time');
      expect((properties['age'] as Map)['type'], 'integer');
      expect((properties['score'] as Map)['type'], 'number');
      expect((properties['active'] as Map)['type'], 'boolean');
      expect((properties['nothing'] as Map)['type'], 'null');
      expect((properties['tags'] as Map)['type'], 'array');
      expect(((properties['tags'] as Map)['items'] as Map)['type'], 'string');
      expect(((properties['empty'] as Map)['items'] as Map), isEmpty);
      final itemSchema =
          ((properties['items'] as Map)['items'] as Map<String, dynamic>);
      expect(itemSchema['type'], 'object');
      final itemProps = itemSchema['properties'] as Map<String, dynamic>;
      expect(itemProps.keys, containsAll(['id', 'label', 'extra']));
      expect((itemProps['id'] as Map)['type'], 'integer');
      expect((itemProps['label'] as Map)['type'], 'string');
      expect((itemProps['extra'] as Map)['type'], 'boolean');
      expect(itemSchema['required'], ['id', 'label']);
      final required = schema['required'] as List;
      expect(required, containsAll(properties.keys));
      expect(required.length, properties.length);
    });

    test('supports options, mixed values, and invalid JSON text', () {
      final flexible = generateJsonSchema(
        {'email': 'ada@example.com', 'age': 36},
        allPropertiesRequired: false,
        detectFormats: false,
      );
      expect(flexible.containsKey('required'), isFalse);
      final properties = flexible['properties'] as Map<String, dynamic>;
      expect((properties['email'] as Map).containsKey('format'), isFalse);

      final mixed = generateJsonSchema([1, 'two', true]);
      final mixedItems = (mixed['items'] as Map)['type'] as List;
      expect(mixedItems, containsAll(['integer', 'string', 'boolean']));
      expect((generateJsonSchema([1, 2.5])['items'] as Map)['type'], 'number');
      expect((generateJsonSchema([1, 2])['items'] as Map)['type'], 'integer');
      final anyOfSchema = generateJsonSchema([
        {'a': 1},
        'text',
      ]);
      final anyOf = (anyOfSchema['items'] as Map)['anyOf'] as List;
      expect(anyOf.any((entry) => (entry as Map)['type'] == 'object'), isTrue);
      expect(anyOf.any((entry) => (entry as Map)['type'] == 'string'), isTrue);

      final pretty = generateJsonSchemaText('{"a": 1}', title: 'Sample');
      expect(pretty, contains('"title": "Sample"'));
      expect(pretty, contains('\n'));
      expect(() => generateJsonSchemaText('{bad'), throwsFormatException);
    });
  });

  group('Punycode Converter', () {
    test('encodes and decodes RFC 3492 labels and domains', () {
      expect(punycodeEncodeLabel('mañana'), 'maana-pta');
      expect(punycodeDecodeLabel('maana-pta'), 'mañana');
      expect(punycodeEncodeLabel('bücher'), 'bcher-kva');
      expect(punycodeDecodeLabel('bcher-kva'), 'bücher');
      expect(punycodeEncodeLabel('例子'), 'fsqu00a');
      expect(punycodeDecodeLabel('fsqu00a'), '例子');
      expect(punycodeEncodeLabel('😀'), 'e28h');
      expect(punycodeDecodeLabel('e28h'), '😀');
      expect(punycodeEncodeLabel('abc'), 'abc-');
      expect(punycodeDecodeLabel('abc-'), 'abc');
      expect(punycodeEncodeLabel(''), '');
      expect(punycodeDecodeLabel(''), '');

      expect(punycodeEncodeDomain('münchen.de'), 'xn--mnchen-3ya.de');
      expect(punycodeDecodeDomain('xn--mnchen-3ya.de'), 'münchen.de');
      expect(punycodeEncodeDomain('例子.测试'), 'xn--fsqu00a.xn--0zwm56d');
      expect(punycodeDecodeDomain('XN--FSQU00A.xn--0zwm56d'), '例子.测试');
      expect(punycodeEncodeDomain('Example.COM.'), 'example.com.');
      expect(punycodeDecodeDomain('example.com'), 'example.com');
    });

    test('rejects malformed labels and domains', () {
      expect(() => punycodeEncodeDomain('   '), throwsFormatException);
      expect(() => punycodeEncodeDomain('a..b'), throwsFormatException);
      expect(() => punycodeEncodeDomain('.a'), throwsFormatException);
      expect(() => punycodeDecodeDomain('xn--'), throwsFormatException);
      expect(() => punycodeDecodeDomain('xn--!'), throwsFormatException);
      expect(() => punycodeDecodeLabel('abc~'), throwsFormatException);
      expect(() => punycodeDecodeLabel('\\u00e9'), throwsFormatException);
      expect(() => punycodeDecodeLabel('!'), throwsFormatException);
    });
  });

  group('Slug Generator', () {
    test('creates clean slugs with options', () {
      expect(slugify('Hello, World!'), 'hello-world');
      expect(slugify('  Café Crème — Déjà Vu  '), 'cafe-creme-deja-vu');
      expect(slugify('A__B   C'), 'a-b-c');
      expect(slugify('Straße & Æsir'), 'strasse-aesir');
      expect(slugify('Hello World', separator: '_'), 'hello_world');
      expect(slugify('Hello World', separator: '.'), 'hello.world');
      expect(slugify('Hello World', separator: ''), 'helloworld');
      expect(slugify('Hello World', lowercase: false), 'Hello-World');
      expect(slugify('Привет мир'), '');
      expect(slugify('Привет мир', asciiOnly: false), 'привет-мир');
      expect(
        slugify('Привет Мир', asciiOnly: false, lowercase: false),
        'Привет-Мир',
      );
      expect(slugify('Hello Wonderful World', maxLength: 6), 'hello');
      expect(slugify('Hello Wonderful World', maxLength: 10), 'hello-wond');
      expect(slugify('   !!!   '), '');
      expect(slugify(''), '');
    });

    test('validates separator and max length', () {
      expect(() => slugify('Hello', separator: ' '), throwsArgumentError);
      expect(() => slugify('Hello', separator: 'a'), throwsArgumentError);
      expect(() => slugify('Hello', maxLength: -1), throwsArgumentError);
      expect(() => slugify('Hello', separator: '1'), throwsArgumentError);
    });
  });

  group('SSH Public Key Inspector', () {
    const edKey =
        'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIl1LdfurI2HPPG/wtcEjKXDqH6jKC2bjvQXtnI3zdUr user@example.com';
    const rsaKey =
        'ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAAAgQDPaWzvMtwJzUUORR5q6i0Y3uGBojxfJmlsmDU2Xz2s0nGoOw5CNYDOzBKqITuvGcsdWy4iq0asbznaihQ+vYtsE8YKTzItxsMoe35lwP7YL5w1Yb/PkLQG3kC+jyi6QG6VSH44sGLqP+Oy1vL+wuJo1gzDIwIdAcI4abW+co3qPQ== rsa@example.com';
    const ecKey =
        'ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBJZM6OnunbnpDgNdnWXPp4/ZjHrVwmU4VszzZb5Pupe13FYhM5WY1wisE90sGCnGC4I3foEhw1ZTmDnQcjqDKSc= ec@example.com';

    test('parses OpenSSH keys and computes fingerprints', () {
      final ed = parseSshPublicKey(edKey);
      expect(ed.keyType, 'ssh-ed25519');
      expect(ed.displayType, 'Ed25519');
      expect(ed.bitLength, 256);
      expect(ed.comment, 'user@example.com');
      expect(ed.curve, isNull);
      expect(
        ed.sha256Fingerprint,
        'SHA256:182gTV3lhfakt7euuxNufkB5UiyORW0WsaSoe+/B1JU',
      );
      expect(
        ed.md5Fingerprint,
        '0e:08:d0:39:c6:0c:73:32:56:5d:f7:d9:6d:7a:d1:86',
      );
      expect(ed.report, contains('Algorithm: ssh-ed25519'));
      expect(ed.report, contains('Bits: 256'));
      expect(ed.report, contains('SHA256: SHA256:'));

      final rsa = parseSshPublicKey(rsaKey);
      expect(rsa.keyType, 'ssh-rsa');
      expect(rsa.displayType, 'RSA');
      expect(rsa.bitLength, 1024);
      expect(rsa.comment, 'rsa@example.com');
      expect(
        rsa.sha256Fingerprint,
        'SHA256:wUEDygfdHD5QMRkF/DvwZUGCrSyh1anEZhpPTelouf4',
      );
      expect(
        rsa.md5Fingerprint,
        'fc:58:0d:12:8e:45:db:eb:27:23:ae:c0:49:6a:81:04',
      );

      final ec = parseSshPublicKey(ecKey);
      expect(ec.keyType, 'ecdsa-sha2-nistp256');
      expect(ec.displayType, 'ECDSA (nistp256)');
      expect(ec.bitLength, 256);
      expect(ec.curve, 'nistp256');
      expect(ec.comment, 'ec@example.com');
      expect(
        ec.sha256Fingerprint,
        'SHA256:NesJcUqHn7cYtfEg0WIEGDKk+YvwJiFijeg7dWbEsGo',
      );
      expect(
        ec.md5Fingerprint,
        'a4:4f:b9:cf:70:c2:21:ff:06:71:b4:cc:e0:be:24:80',
      );

      expect(
        sshSha256Fingerprint(ed.blob),
        'SHA256:182gTV3lhfakt7euuxNufkB5UiyORW0WsaSoe+/B1JU',
      );
      expect(sshMd5Fingerprint(ed.blob), ed.md5Fingerprint);

      final withOptions = parseSshPublicKey(
        '# comment line\n\nno-pty,command="echo hi" $edKey',
      );
      expect(withOptions.keyType, 'ssh-ed25519');
      expect(withOptions.comment, 'user@example.com');
      final noComment = parseSshPublicKey(edKey.split(' ').take(2).join(' '));
      expect(noComment.comment, isEmpty);
    });

    test('rejects malformed and unsupported keys', () {
      expect(() => parseSshPublicKey('   '), throwsFormatException);
      expect(() => parseSshPublicKey('not a key'), throwsFormatException);
      expect(() => parseSshPublicKey('ssh-rsa !!!'), throwsFormatException);
      expect(
        () => parseSshPublicKey(edKey.replaceFirst('ssh-ed25519', 'ssh-rsa')),
        throwsFormatException,
      );
      expect(
        () => parseSshPublicKey('---- BEGIN SSH2 PUBLIC KEY ----'),
        throwsFormatException,
      );
      final parts = edKey.split(' ');
      final trailing = [...base64.decode(parts[1]), 1];
      expect(
        () => parseSshPublicKey('${parts[0]} ${base64.encode(trailing)}'),
        throwsFormatException,
      );
      expect(
        () => parseSshPublicKey("${parts[0]} ${parts[1]} comment 'quoted"),
        returnsNormally,
      );
    });
  });

  group('CSV to SQL Generator', () {
    test('parses CSV quoting, delimiters, blank lines, BOMs, and newlines', () {
      final rows = parseCsvGrid(
        '\uFEFFname,note\r\nAda,"Hello, ""world"""\r\n\r\nGrace,"line1\nline2"\r\n',
      );
      expect(rows.length, 3);
      expect(rows[0], ['name', 'note']);
      expect(rows[1], ['Ada', 'Hello, "world"']);
      expect(rows[2], ['Grace', 'line1\nline2']);
      expect(parseCsvGrid('a;b\n1;2\n', delimiter: ';'), [
        ['a', 'b'],
        ['1', '2'],
      ]);
      expect(parseCsvGrid('a,b\n"",x\n'), [
        ['a', 'b'],
        ['', 'x'],
      ]);
      expect(() => parseCsvGrid('a', delimiter: '::'), throwsArgumentError);
      expect(() => parseCsvGrid('a,"b'), throwsFormatException);
    });

    test('generates INSERT statements with escaping and batching', () {
      final sql = csvToSqlInserts(
        'id,name,note\n1,Ada,"O\'Reilly"\n2,Grace,\n',
        tableName: 'app.users',
      );
      expect(
        sql,
        'INSERT INTO "app"."users" ("id", "name", "note") VALUES (1, \'Ada\', \'O\'\'Reilly\');\n\n'
        'INSERT INTO "app"."users" ("id", "name", "note") VALUES (2, \'Grace\', NULL);',
      );

      final batched = csvToSqlInserts(
        '1,Ada\n2,Grace\n',
        tableName: 'users',
        firstRowHasHeaders: false,
        inferNumbers: false,
        rowsPerInsert: 2,
      );
      expect(
        batched,
        'INSERT INTO "users" ("column1", "column2") VALUES\n'
        '  (\'1\', \'Ada\'),\n'
        '  (\'2\', \'Grace\');',
      );

      final options = csvToSqlInserts(
        'code,empty,space,big\n00123,, 42 ,1.5e3\n',
        tableName: 't',
        emptyCellsAsNull: false,
      );
      expect(
        options,
        'INSERT INTO "t" ("code", "empty", "space", "big") VALUES '
        "('00123', '', 42, 1.5e3);",
      );
    });

    test('validates table names, headers, row widths, and empty data', () {
      expect(() => csvToSqlInserts('  ', tableName: 't'), throwsArgumentError);
      expect(
        () => csvToSqlInserts('a\n1\n', tableName: ''),
        throwsArgumentError,
      );
      expect(
        () => csvToSqlInserts('a\n1\n', tableName: 'app.'),
        throwsArgumentError,
      );
      expect(
        () => csvToSqlInserts('a,b\n', tableName: 't'),
        throwsArgumentError,
      );
      expect(
        () => csvToSqlInserts('a,a\n1,2\n', tableName: 't'),
        throwsFormatException,
      );
      expect(
        () => csvToSqlInserts(',b\n1,2\n', tableName: 't'),
        throwsFormatException,
      );
      expect(
        () => csvToSqlInserts('a,b\n1\n', tableName: 't'),
        throwsFormatException,
      );
    });
  });

  group('Markdown Lint', () {
    test('accepts clean Markdown and front matter', () {
      const clean =
          '# Title\n\n## Section\n\nSome text.\n\n```dart\nfinal value = 1;\n```\n\n- item\n';
      expect(lintMarkdown(clean), isEmpty);
      expect(lintMarkdown('---\ntitle: Test\n---\n\n# Heading\n'), isEmpty);
      expect(lintMarkdown('   \n\n'), isEmpty);
      expect(formatMarkdownLintReport(const []), 'No Markdown issues found.');
    });

    test('flags headings, whitespace, blank lines, and line length', () {
      final jumped = lintMarkdown('# One\n\n### Three\n');
      expect(
        jumped.any(
          (issue) => issue.rule == 'heading-increment' && issue.line == 3,
        ),
        isTrue,
      );
      expect(
        lintMarkdown('# Title\ntext\n').any(
          (issue) => issue.rule == 'heading-blank-lines' && issue.line == 1,
        ),
        isTrue,
      );
      expect(
        lintMarkdown(
          '  # Indented\n',
        ).any((issue) => issue.rule == 'heading-indentation'),
        isTrue,
      );
      expect(
        lintMarkdown(
          '##Missing\n',
        ).any((issue) => issue.rule == 'heading-missing-space'),
        isTrue,
      );
      expect(
        lintMarkdown(
          'Hello   \n',
        ).any((issue) => issue.rule == 'trailing-whitespace'),
        isTrue,
      );
      expect(
        lintMarkdown(
          'Hello  \n',
        ).any((issue) => issue.rule == 'trailing-whitespace'),
        isFalse,
      );
      expect(
        lintMarkdown('Hello\tworld\n').any((issue) => issue.rule == 'no-tabs'),
        isTrue,
      );
      expect(
        lintMarkdown(
          'a\n\n\nb\n',
        ).any((issue) => issue.rule == 'no-multiple-blanks' && issue.line == 3),
        isTrue,
      );
      expect(
        lintMarkdown(
          '${'a' * 20}\n',
          maxLineLength: 10,
        ).any((issue) => issue.rule == 'line-length'),
        isTrue,
      );
      expect(() => lintMarkdown('a', maxLineLength: 0), throwsArgumentError);
    });

    test('checks code fences, newline endings, and report formatting', () {
      final noLanguage = lintMarkdown('```\ncode\n```\n');
      expect(
        noLanguage
            .where((issue) => issue.rule == 'fenced-code-language')
            .length,
        1,
      );
      expect(
        lintMarkdown(
          'text\n```dart\ncode\n```\nmore\n',
        ).any((issue) => issue.rule == 'fenced-code-blank-lines'),
        isTrue,
      );
      final unclosed = lintMarkdown('```dart\ncode\n');
      expect(
        unclosed.any(
          (issue) =>
              issue.rule == 'fenced-code-unclosed' &&
              issue.severity == MarkdownLintSeverity.error,
        ),
        isTrue,
      );
      expect(
        lintMarkdown('Hello').any((issue) => issue.rule == 'eof-newline'),
        isTrue,
      );
      expect(
        lintMarkdown('Hello\n\n').any((issue) => issue.rule == 'eof-newline'),
        isTrue,
      );
      final report = formatMarkdownLintReport(unclosed);
      expect(report, contains('1 issue(s): 1 error(s), 0 warning(s)'));
      expect(report, contains('ERROR line 1 [fenced-code-unclosed]'));
    });
  });

  group('Quoted-Printable Encoder/Decoder', () {
    test('encodes text, UTF-8 bytes, trailing whitespace, and wraps', () {
      expect(quotedPrintableEncode('Hello, World!'), 'Hello, World!');
      expect(quotedPrintableEncode('Café = test'), 'Caf=C3=A9 =3D test');
      expect(quotedPrintableEncode('Hi '), 'Hi=20');
      expect(quotedPrintableEncode('Hi\t'), 'Hi=09');
      expect(quotedPrintableEncode('a\nb'), 'a\nb');
      expect(quotedPrintableEncode('a\n'), 'a\n');
      expect(quotedPrintableEncode(''), '');
      expect(
        quotedPrintableEncode('abcdefghij', lineLength: 5),
        'abcd=\nefgh=\nij',
      );
      expect(
        utf8.decode(quotedPrintableDecode('abcd=\nefgh=\r\nij')),
        'abcdefghij',
      );
      expect(
        utf8.decode(quotedPrintableDecode('abcd=\nefgh=\nij')),
        'abcdefghij',
      );
      const sample = 'Café = test\nSecond line with trailing \n';
      expect(
        quotedPrintableDecodeText(
          quotedPrintableEncode(sample, lineLength: 12),
        ),
        sample,
      );
      expect(
        () => quotedPrintableEncode('x', lineLength: 3),
        throwsArgumentError,
      );
    });

    test('decodes escapes, raw Unicode, and rejects invalid input', () {
      expect(quotedPrintableDecodeText('Caf=C3=a9'), 'Café');
      expect(quotedPrintableDecodeText('Café'), 'Café');
      expect(quotedPrintableDecodeText('😀 =F0=9F=98=80'), '😀 😀');
      expect(quotedPrintableDecode(''), isEmpty);
      expect(() => quotedPrintableDecode('abc='), throwsFormatException);
      expect(() => quotedPrintableDecode('=ZZ'), throwsFormatException);
      expect(() => quotedPrintableDecode('=1'), throwsFormatException);
      expect(() => quotedPrintableDecode('=\r'), throwsFormatException);
      expect(() => quotedPrintableDecodeText('=FF'), throwsFormatException);
    });
  });

  group('Color Name Finder', () {
    test('parses hex and RGB color inputs', () {
      expect(namedColors.length, 148);
      final coral = parseColorInput('#ff7f50')!;
      expect([coral.r, coral.g, coral.b], [255, 127, 80]);
      expect(coral.hex, '#FF7F50');
      expect(coral.rgbLabel, 'rgb(255, 127, 80)');
      final short = parseColorInput('#f80')!;
      expect([short.r, short.g, short.b], [255, 136, 0]);
      final noHash = parseColorInput('00ff00')!;
      expect([noHash.r, noHash.g, noHash.b], [0, 255, 0]);
      final rgb = parseColorInput('rgb(12, 34, 56)')!;
      expect([rgb.r, rgb.g, rgb.b], [12, 34, 56]);
      final rgba = parseColorInput('RGBA(12,34,56,0.5)')!;
      expect([rgba.r, rgba.g, rgba.b], [12, 34, 56]);
      expect(parseColorInput('#12345678')!.hex, '#123456');
      expect(parseColorInput('#ggg'), isNull);
      expect(parseColorInput('rgb(300,0,0)'), isNull);
      expect(parseColorInput('rgb(1,2)'), isNull);
      expect(parseColorInput('rgba(1,2,3,2)'), isNull);
      expect(parseColorInput('#1234'), isNull);
      expect(parseColorInput(''), isNull);
    });

    test('finds nearest colors and searches the catalog', () {
      expect(findNearestColorName(255, 127, 80).name, 'coral');
      expect(findNearestColorName(0, 0, 0).name, 'black');
      expect(findNearestColorName(255, 255, 255).name, 'white');
      expect(findNearestColorName(254, 254, 254).name, 'white');
      expect(findNearestColorName(255, 128, 80).name, 'coral');
      final closest = nearestNamedColors(255, 127, 80, limit: 5);
      expect(closest.first.color.name, 'coral');
      expect(closest.first.isExact, isTrue);
      expect(closest.first.distance, 0);
      expect(closest.first.similarity, 100);
      expect(closest.length, 5);
      for (var index = 1; index < closest.length; index++) {
        expect(
          closest[index].distance,
          greaterThanOrEqualTo(closest[index - 1].distance),
        );
        expect(closest[index].similarity, inInclusiveRange(0, 100));
      }
      expect(() => findNearestColorName(-1, 0, 0), throwsRangeError);
      expect(() => nearestNamedColors(0, 0, 0, limit: 0), throwsArgumentError);

      expect(searchNamedColors('rebecca').single.name, 'rebeccapurple');
      expect(
        searchNamedColors('#FF7F').map((color) => color.name),
        contains('coral'),
      );
      expect(
        searchNamedColors('grey').map((color) => color.name),
        containsAll(['grey', 'darkgrey']),
      );
      expect(searchNamedColors('').length, 148);
      expect(searchNamedColors('zzzz-no-color'), isEmpty);
    });
  });

  group('Unit Converter', () {
    test(
      'converts length, mass, volume, speed, time, data, pressure, energy, angle',
      () {
        expect(
          convertUnit(
            1,
            category: UnitCategory.length,
            fromId: 'kilometer',
            toId: 'meter',
          ),
          1000,
        );
        expect(
          convertUnit(
            1,
            category: UnitCategory.length,
            fromId: 'mile',
            toId: 'meter',
          ),
          closeTo(1609.344, 1e-9),
        );
        expect(
          convertUnit(
            1,
            category: UnitCategory.length,
            fromId: 'inch',
            toId: 'centimeter',
          ),
          closeTo(2.54, 1e-9),
        );
        expect(
          convertUnit(
            1,
            category: UnitCategory.mass,
            fromId: 'kilogram',
            toId: 'pound',
          ),
          closeTo(2.2046226218, 1e-6),
        );
        expect(
          convertUnit(
            1,
            category: UnitCategory.volume,
            fromId: 'us-gallon',
            toId: 'liter',
          ),
          closeTo(3.785411784, 1e-9),
        );
        expect(
          convertUnit(
            36,
            category: UnitCategory.speed,
            fromId: 'kilometer-per-hour',
            toId: 'meter-per-second',
          ),
          closeTo(10, 1e-9),
        );
        expect(
          convertUnit(
            1,
            category: UnitCategory.time,
            fromId: 'day',
            toId: 'hour',
          ),
          24,
        );
        expect(
          convertUnit(
            1,
            category: UnitCategory.data,
            fromId: 'kibibyte',
            toId: 'byte',
          ),
          1024,
        );
        expect(
          convertUnit(
            1,
            category: UnitCategory.data,
            fromId: 'megabyte',
            toId: 'kilobyte',
          ),
          1000,
        );
        expect(
          convertUnit(
            1,
            category: UnitCategory.pressure,
            fromId: 'atmosphere',
            toId: 'pascal',
          ),
          closeTo(101325, 1e-6),
        );
        expect(
          convertUnit(
            1,
            category: UnitCategory.energy,
            fromId: 'kilowatt-hour',
            toId: 'joule',
          ),
          closeTo(3600000, 1e-6),
        );
        expect(
          convertUnit(
            180,
            category: UnitCategory.angle,
            fromId: 'degree',
            toId: 'radian',
          ),
          closeTo(3.141592653589793, 1e-12),
        );
        expect(
          convertUnit(
            7,
            category: UnitCategory.length,
            fromId: 'meter',
            toId: 'meter',
          ),
          7,
        );
        expect(UnitCategory.values.length, 11);
        expect(lengthUnits.length, 10);
      },
    );

    test('converts temperatures, formats values, and validates units', () {
      expect(
        convertUnit(
          0,
          category: UnitCategory.temperature,
          fromId: 'celsius',
          toId: 'fahrenheit',
        ),
        closeTo(32, 1e-9),
      );
      expect(
        convertUnit(
          212,
          category: UnitCategory.temperature,
          fromId: 'fahrenheit',
          toId: 'celsius',
        ),
        closeTo(100, 1e-9),
      );
      expect(
        convertUnit(
          0,
          category: UnitCategory.temperature,
          fromId: 'celsius',
          toId: 'kelvin',
        ),
        closeTo(273.15, 1e-9),
      );
      expect(
        convertUnit(
          0,
          category: UnitCategory.temperature,
          fromId: 'celsius',
          toId: 'rankine',
        ),
        closeTo(491.67, 1e-9),
      );
      expect(
        convertUnit(
          -40,
          category: UnitCategory.temperature,
          fromId: 'fahrenheit',
          toId: 'celsius',
        ),
        closeTo(-40, 1e-9),
      );
      expect(
        convertUnit(
          300,
          category: UnitCategory.temperature,
          fromId: 'kelvin',
          toId: 'celsius',
        ),
        closeTo(26.85, 1e-9),
      );

      expect(formatConversionNumber(100), '100');
      expect(formatConversionNumber(0.5), '0.5');
      expect(formatConversionNumber(-0.0), '0');
      expect(formatConversionNumber(1 / 3), '0.3333333333');
      expect(formatConversionNumber(1e12), '1e12');
      expect(formatConversionNumber(1e-10), '1e-10');

      expect(
        () => convertUnit(
          1,
          category: UnitCategory.length,
          fromId: 'nope',
          toId: 'meter',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertUnit(
          1,
          category: UnitCategory.length,
          fromId: 'meter',
          toId: 'kilogram',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertUnit(
          double.nan,
          category: UnitCategory.length,
          fromId: 'meter',
          toId: 'kilometer',
        ),
        throwsArgumentError,
      );
    });
  });

  group('Roman Numeral Converter', () {
    test('converts standard Roman numerals in both directions', () {
      expect(intToRoman(1), 'I');
      expect(intToRoman(4), 'IV');
      expect(intToRoman(9), 'IX');
      expect(intToRoman(14), 'XIV');
      expect(intToRoman(40), 'XL');
      expect(intToRoman(90), 'XC');
      expect(intToRoman(400), 'CD');
      expect(intToRoman(900), 'CM');
      expect(intToRoman(1987), 'MCMLXXXVII');
      expect(intToRoman(2024), 'MMXXIV');
      expect(intToRoman(3999), 'MMMCMXCIX');
      expect(romanToInt('MMXXIV'), 2024);
      expect(romanToInt('  mmxxiv '), 2024);
      expect(romanToInt('MCMXCIV'), 1994);
      expect(romanToInt(intToRoman(3999)), 3999);
    });

    test('rejects out-of-range and non-canonical numerals', () {
      expect(() => intToRoman(0), throwsRangeError);
      expect(() => intToRoman(4000), throwsRangeError);
      expect(() => intToRoman(-1), throwsRangeError);
      expect(() => romanToInt(''), throwsFormatException);
      expect(() => romanToInt('ABC'), throwsFormatException);
      expect(() => romanToInt('IIII'), throwsFormatException);
      expect(() => romanToInt('VV'), throwsFormatException);
      expect(() => romanToInt('IC'), throwsFormatException);
      expect(() => romanToInt('VX'), throwsFormatException);
      expect(() => romanToInt('MMMM'), throwsFormatException);
    });
  });

  group('Text Chunker', () {
    test('chunks by characters, words, and lines with overlap', () {
      expect(chunkText('abcdefghij', chunkSize: 4), ['abcd', 'efgh', 'ij']);
      expect(chunkText('abcdefghij', chunkSize: 4, overlap: 1), [
        'abcd',
        'defg',
        'ghij',
      ]);
      expect(chunkText('a😀b', chunkSize: 2), ['a😀', 'b']);
      expect(chunkText('short', chunkSize: 10), ['short']);
      expect(chunkText('', chunkSize: 4), isEmpty);
      expect(
        chunkText(
          'one two three four five',
          chunkSize: 2,
          unit: TextChunkUnit.words,
        ),
        ['one two', 'three four', 'five'],
      );
      expect(
        chunkText(
          'one two three four five',
          chunkSize: 2,
          overlap: 1,
          unit: TextChunkUnit.words,
        ),
        ['one two', 'two three', 'three four', 'four five'],
      );
      expect(
        chunkText('   ', chunkSize: 2, unit: TextChunkUnit.words),
        isEmpty,
      );
      expect(
        chunkText(
          'l1\nl2\nl3\nl4\nl5',
          chunkSize: 2,
          unit: TextChunkUnit.lines,
        ),
        ['l1\nl2', 'l3\nl4', 'l5'],
      );
      expect(
        chunkText(
          'l1\r\nl2\r\nl3\r\n',
          chunkSize: 2,
          unit: TextChunkUnit.lines,
        ),
        ['l1\nl2', 'l3'],
      );
      expect(
        chunkText(
          'l1\nl2\nl3\nl4\nl5',
          chunkSize: 2,
          overlap: 1,
          unit: TextChunkUnit.lines,
        ),
        ['l1\nl2', 'l2\nl3', 'l3\nl4', 'l4\nl5'],
      );
    });

    test('validates chunk settings and formats output', () {
      expect(() => chunkText('abc', chunkSize: 0), throwsArgumentError);
      expect(
        () => chunkText('abc', chunkSize: 2, overlap: -1),
        throwsArgumentError,
      );
      expect(
        () => chunkText('abc', chunkSize: 2, overlap: 2),
        throwsArgumentError,
      );
      final chunks = chunkText('abcdefghij', chunkSize: 5);
      final formatted = formatTextChunks(chunks);
      expect(formatted, contains('--- Chunk 1/2 (5 chars) ---'));
      expect(formatted, contains('abcde'));
      expect(formatted, contains('fghij'));
      expect(formatTextChunks(const []), '');
    });
  });

  group('MIME Type Lookup', () {
    test('looks up extensions and media types', () {
      expect(mimeTypes.length, greaterThanOrEqualTo(80));
      expect(lookupMimeTypeForExtension('.png')?.type, 'image/png');
      expect(lookupMimeTypeForExtension('JPG')?.type, 'image/jpeg');
      expect(lookupMimeTypeForExtension('  .html ')?.type, 'text/html');
      expect(
        lookupMimeTypeForExtension('docx')?.type,
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      );
      expect(lookupMimeTypeForExtension('zzz'), isNull);
      expect(lookupMimeTypeForExtension(''), isNull);
      expect(lookupMimeTypeForType('IMAGE/PNG')?.description, 'PNG image');
      expect(lookupMimeTypeForType('nope/nope'), isNull);
      expect(lookupMimeTypeForType(''), isNull);
      expect(
        lookupMimeTypeForExtension('jpeg')?.extensionLabel,
        '.jpg, .jpeg, .jpe',
      );
    });

    test('searches by type, description, and extension', () {
      expect(
        searchMimeTypes('pdf').map((info) => info.type),
        contains('application/pdf'),
      );
      final images = searchMimeTypes('image/');
      expect(images.length, greaterThanOrEqualTo(8));
      expect(images.every((info) => info.type.startsWith('image/')), isTrue);
      expect(searchMimeTypes('.woff2').single.type, 'font/woff2');
      expect(
        searchMimeTypes('spreadsheet').map((info) => info.type),
        contains(
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        ),
      );
      expect(searchMimeTypes('zzzz-no-match'), isEmpty);
      expect(searchMimeTypes('').length, mimeTypes.length);
    });
  });

  group('Number to Words Converter', () {
    test('spells numbers across scales and negative values', () {
      expect(numberToWords(0), 'zero');
      expect(numberToWords(1), 'one');
      expect(numberToWords(13), 'thirteen');
      expect(numberToWords(21), 'twenty-one');
      expect(numberToWords(99), 'ninety-nine');
      expect(numberToWords(100), 'one hundred');
      expect(numberToWords(101), 'one hundred one');
      expect(numberToWords(115), 'one hundred fifteen');
      expect(numberToWords(999), 'nine hundred ninety-nine');
      expect(numberToWords(1000), 'one thousand');
      expect(numberToWords(1001), 'one thousand one');
      expect(numberToWords(12345), 'twelve thousand three hundred forty-five');
      expect(numberToWords(1000000), 'one million');
      expect(numberToWords(1000001), 'one million one');
      expect(numberToWords(1000000000), 'one billion');
      expect(
        numberToWords(1234567890),
        'one billion two hundred thirty-four million five hundred sixty-seven thousand eight hundred ninety',
      );
      expect(
        numberToWords(999999999999999999),
        'nine hundred ninety-nine quadrillion nine hundred ninety-nine trillion nine hundred ninety-nine billion nine hundred ninety-nine million nine hundred ninety-nine thousand nine hundred ninety-nine',
      );
      expect(numberToWords(-42), 'negative forty-two');
    });

    test('rejects values outside the 18-digit range', () {
      expect(() => numberToWords(1000000000000000000), throwsRangeError);
      expect(() => numberToWords(-1000000000000000000), throwsRangeError);
    });
  });

  group('Age Calculator', () {
    test('parses and formats ISO dates with validation', () {
      expect(parseIsoDate('1990-05-15'), DateTime.utc(1990, 5, 15));
      expect(parseIsoDate(' 2024/2/29 '), DateTime.utc(2024, 2, 29));
      expect(formatIsoDate(DateTime.utc(2024, 2, 5)), '2024-02-05');
      expect(() => parseIsoDate(''), throwsFormatException);
      expect(() => parseIsoDate('not a date'), throwsFormatException);
      expect(() => parseIsoDate('2023-02-29'), throwsFormatException);
      expect(() => parseIsoDate('2024-13-01'), throwsFormatException);
      expect(() => parseIsoDate('2024-00-10'), throwsFormatException);
      expect(() => parseIsoDate('2024-04-31'), throwsFormatException);
    });

    test('calculates exact age, totals, and next birthday', () {
      final birth = parseIsoDate('1990-05-15');
      final birthday = calculateAge(birth, asOf: DateTime.utc(2024, 5, 15));
      expect(birthday.years, 34);
      expect(birthday.months, 0);
      expect(birthday.days, 0);
      expect(birthday.totalDays, 12419);
      expect(birthday.totalWeeks, 1774);
      expect(birthday.totalMonths, 408);
      expect(birthday.isBirthdayToday, isTrue);
      expect(birthday.daysUntilNextBirthday, 0);
      expect(birthday.nextBirthday, DateTime.utc(2024, 5, 15));
      expect(birthday.nextBirthdayAge, 34);
      expect(formatAgeResult(birthday), '34 years, 0 months, 0 days');

      final dayBefore = calculateAge(birth, asOf: DateTime.utc(2024, 5, 14));
      expect(dayBefore.years, 33);
      expect(dayBefore.months, 11);
      expect(dayBefore.days, 29);
      expect(dayBefore.totalDays, 12418);
      expect(dayBefore.isBirthdayToday, isFalse);
      expect(dayBefore.daysUntilNextBirthday, 1);
      expect(dayBefore.nextBirthdayAge, 34);

      final dayAfter = calculateAge(birth, asOf: DateTime.utc(2024, 6, 16));
      expect(dayAfter.years, 34);
      expect(dayAfter.months, 1);
      expect(dayAfter.days, 1);
      expect(dayAfter.nextBirthday, DateTime.utc(2025, 5, 15));
      expect(dayAfter.daysUntilNextBirthday, 333);
      expect(dayAfter.nextBirthdayAge, 35);

      final monthEnd = calculateAge(
        DateTime.utc(2000, 1, 31),
        asOf: DateTime.utc(2000, 3, 1),
      );
      expect(monthEnd.years, 0);
      expect(monthEnd.months, 1);
      expect(monthEnd.days, 1);

      final leap = calculateAge(
        DateTime.utc(2000, 2, 29),
        asOf: DateTime.utc(2023, 2, 28),
      );
      expect(leap.years, 23);
      expect(leap.months, 0);
      expect(leap.days, 0);
      expect(leap.isBirthdayToday, isTrue);
      final leapAfter = calculateAge(
        DateTime.utc(2000, 2, 29),
        asOf: DateTime.utc(2023, 3, 1),
      );
      expect(leapAfter.years, 23);
      expect(leapAfter.months, 0);
      expect(leapAfter.days, 1);
      expect(leapAfter.nextBirthday, DateTime.utc(2024, 2, 29));
      expect(leapAfter.daysUntilNextBirthday, 365);
      expect(leapAfter.nextBirthdayAge, 24);

      expect(
        () => calculateAge(birth, asOf: DateTime.utc(1990, 5, 14)),
        throwsArgumentError,
      );
    });
  });

  group('Base62 Encoder/Decoder', () {
    test('encodes and decodes BigInt values and bytes', () {
      expect(base62Alphabet.length, 62);
      expect(base62EncodeBigInt(BigInt.zero), '0');
      expect(base62EncodeBigInt(BigInt.one), '1');
      expect(base62EncodeBigInt(BigInt.from(10)), 'A');
      expect(base62EncodeBigInt(BigInt.from(35)), 'Z');
      expect(base62EncodeBigInt(BigInt.from(36)), 'a');
      expect(base62EncodeBigInt(BigInt.from(61)), 'z');
      expect(base62EncodeBigInt(BigInt.from(62)), '10');
      expect(base62EncodeBigInt(BigInt.from(3843)), 'zz');
      expect(base62EncodeBigInt(BigInt.from(3844)), '100');
      expect(base62DecodeBigInt('zz'), BigInt.from(3843));
      expect(base62DecodeBigInt(' 1 0 '), BigInt.from(62));
      expect(() => base62EncodeBigInt(BigInt.from(-1)), throwsArgumentError);
      expect(() => base62DecodeBigInt(''), throwsFormatException);
      expect(() => base62DecodeBigInt('abc?'), throwsFormatException);
      expect(() => base62DecodeBigInt('é'), throwsFormatException);

      expect(base62Encode(const []), '');
      expect(base62Decode(''), isEmpty);
      expect(base62Encode(const [0, 0]), '00');
      expect(base62Decode('00'), [0, 0]);
      expect(base62Encode(const [0, 0, 1]), '001');
      expect(base62Decode('001'), [0, 0, 1]);
      const bytes = [0, 1, 255, 10, 128];
      expect(base62Decode(base62Encode(bytes)), bytes);
      const text = 'Hello world!';
      expect(utf8.decode(base62Decode(base62Encode(utf8.encode(text)))), text);
      expect(() => base62Decode('abc?'), throwsFormatException);
    });
  });

  group('ULID Generator', () {
    test('generates canonically formatted sortable ULIDs', () {
      expect(ulidAlphabet.length, 32);
      expect(ulidAlphabet.contains('I'), isFalse);
      expect(ulidAlphabet.contains('L'), isFalse);
      expect(ulidAlphabet.contains('O'), isFalse);
      expect(ulidAlphabet.contains('U'), isFalse);

      final fixed = DateTime.utc(2024, 1, 2, 3, 4, 5, 678);
      final generated = generateUlid(timestamp: fixed);
      expect(generated.length, 26);
      expect(
        generated.runes.every(
          (rune) => ulidAlphabet.contains(String.fromCharCode(rune)),
        ),
        isTrue,
      );
      expect('01234567'.contains(generated[0]), isTrue);
      final parsed = parseUlid(generated);
      expect(parsed.ulid, generated);
      expect(parsed.timestamp, fixed);
      expect(parsed.randomness.length, 16);
      expect(
        parsed.report,
        contains('Timestamp (ms): ${fixed.millisecondsSinceEpoch}'),
      );

      final later = generateUlid(
        timestamp: fixed.add(const Duration(seconds: 1)),
      );
      expect(generated.compareTo(later), lessThan(0));
      final batch = List.generate(50, (_) => generateUlid(timestamp: fixed));
      expect(batch.toSet().length, 50);
      expect(
        () => generateUlid(
          timestamp: DateTime.fromMillisecondsSinceEpoch(-1, isUtc: true),
        ),
        throwsRangeError,
      );
    });

    test('parses known ULIDs and validates malformed input', () {
      const sample = '01ARZ3NDEKTSV4RRFFQ69G5FAV';
      final info = parseUlid(sample);
      expect(info.timestampMs, 1469922850259);
      expect(info.timestamp, DateTime.utc(2016, 7, 30, 23, 54, 10, 259));
      expect(info.timestamp.toIso8601String(), '2016-07-30T23:54:10.259Z');
      expect(info.randomness, 'TSV4RRFFQ69G5FAV');
      expect(info.ulid, sample);
      expect(
        parseUlid('  ${sample.toLowerCase()} ').timestampMs,
        1469922850259,
      );
      expect(() => parseUlid(''), throwsFormatException);
      expect(() => parseUlid(sample.substring(0, 25)), throwsFormatException);
      expect(() => parseUlid('${sample}0'), throwsFormatException);
      expect(
        () => parseUlid('01ARZ3NDEKTSV4RRFFQ69G5FAI'),
        throwsFormatException,
      );
      expect(
        () => parseUlid('Z1ARZ3NDEKTSV4RRFFQ69G5FAV'),
        throwsFormatException,
      );
    });
  });

  group('Image Levels', () {
    test('applies input/output levels and gamma', () {
      final source = img.Image(width: 3, height: 1);
      source.setPixelRgb(0, 0, 50, 50, 50);
      source.setPixelRgb(1, 0, 125, 125, 125);
      source.setPixelRgb(2, 0, 200, 200, 200);

      final identity = ImageLevels.apply(source, const ImageLevelsConfig());
      expect(
        [for (var x = 0; x < 3; x++) identity.getPixel(x, 0).r.toInt()],
        [50, 125, 200],
      );

      final clipped = ImageLevels.apply(
        source,
        const ImageLevelsConfig(inputBlack: 50, inputWhite: 200),
      );
      expect(clipped.getPixel(0, 0).r.toInt(), 0);
      expect(clipped.getPixel(1, 0).r.toInt(), 128);
      expect(clipped.getPixel(2, 0).r.toInt(), 255);

      final mid = img.Image(width: 1, height: 1);
      mid.setPixelRgb(0, 0, 128, 128, 128);
      expect(
        ImageLevels.apply(
          mid,
          const ImageLevelsConfig(gamma: 2.0),
        ).getPixel(0, 0).r.toInt(),
        181,
      );
      expect(
        ImageLevels.apply(
          mid,
          const ImageLevelsConfig(gamma: 0.5),
        ).getPixel(0, 0).r.toInt(),
        64,
      );
      expect(
        ImageLevels.apply(
          mid,
          const ImageLevelsConfig(outputBlack: 50, outputWhite: 200),
        ).getPixel(0, 0).r.toInt(),
        125,
      );
      expect(const ImageLevelsConfig().isIdentity, isTrue);
      expect(const ImageLevelsConfig(inputBlack: 10).isIdentity, isFalse);
    });

    test('preserves alpha, processes bytes, and validates config', () {
      final alpha = img.Image(width: 2, height: 1, numChannels: 4);
      alpha.setPixelRgba(0, 0, 128, 128, 128, 0);
      alpha.setPixelRgba(1, 0, 128, 128, 128, 128);
      final out = ImageLevels.apply(alpha, const ImageLevelsConfig(gamma: 2.0));
      expect(out.getPixel(0, 0).a.toInt(), 0);
      expect(out.getPixel(1, 0).a.toInt(), 128);
      expect(out.getPixel(1, 0).r.toInt(), 181);

      final pngBytes = Uint8List.fromList(img.encodePng(alpha));
      final png = ImageLevels.applyBytes(
        pngBytes,
        config: const ImageLevelsConfig(inputBlack: 100, inputWhite: 200),
      );
      final decodedPng = img.decodeImage(png)!;
      expect(decodedPng.width, 2);
      final jpg = ImageLevels.applyBytes(pngBytes, outputFormat: 'jpg');
      expect(img.decodeImage(jpg), isNotNull);

      expect(
        () => ImageLevels.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageLevels.apply(
          alpha,
          const ImageLevelsConfig(inputBlack: 200, inputWhite: 200),
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageLevels.apply(alpha, const ImageLevelsConfig(gamma: 0)),
        throwsArgumentError,
      );
      expect(
        () => ImageLevels.apply(
          alpha,
          const ImageLevelsConfig(outputBlack: 200, outputWhite: 100),
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageLevels.apply(alpha, const ImageLevelsConfig(inputBlack: -1)),
        throwsArgumentError,
      );
      expect(
        () =>
            ImageLevels.apply(alpha, const ImageLevelsConfig(outputWhite: 256)),
        throwsArgumentError,
      );
    });
  });

  group('Markdown Table to CSV', () {
    test('parses tables, alignments, escaped pipes, code spans, padding', () {
      const markdown =
          'Intro\n\n| Name | Score | Notes |\n| :--- | ---: | :---: |\n| Ada | 10 | `a|b` |\n| Grace | 9 | escaped \\| pipe |\n| Short | 8 |\n\nOutro\n';
      final table = parseMarkdownTable(markdown);
      expect(table.headers, ['Name', 'Score', 'Notes']);
      expect(table.alignments, ['left', 'right', 'center']);
      expect(table.columnCount, 3);
      expect(table.rows.length, 3);
      expect(table.rows[0], ['Ada', '10', '`a|b`']);
      expect(table.rows[1], ['Grace', '9', 'escaped | pipe']);
      expect(table.rows[2], ['Short', '8', '']);

      expect(parseMarkdownTableRow('| a | b |'), ['a', 'b']);
      expect(parseMarkdownTableRow('a | b'), ['a', 'b']);
      expect(parseMarkdownTableRow('| a \\| b | `c|d` |'), ['a | b', '`c|d`']);
      expect(parseMarkdownTableRow('| a || c |'), ['a', '', 'c']);
      expect(parseMarkdownTableRow(''), isEmpty);

      final noPipes = parseMarkdownTable('Name | Age\n--- | ---\nAda | 36');
      expect(noPipes.headers, ['Name', 'Age']);
      expect(noPipes.rows, [
        ['Ada', '36'],
      ]);

      final multiple = parseMarkdownTable(
        '| A |\n| --- |\n| 1 |\n\n| B |\n| --- |\n| 2 |\n',
      );
      expect(multiple.headers, ['A']);
      expect(multiple.rows, [
        ['1'],
      ]);
    });

    test('converts to CSV with quoting, delimiters, and header options', () {
      const markdown =
          '| Name | Note |\n| --- | --- |\n| Ada | "hi", there |\n| Grace | plain |\n';
      expect(
        markdownTableToCsv(markdown),
        'Name,Note\nAda,"""hi"", there"\nGrace,plain',
      );
      expect(
        markdownTableToCsv(markdown, includeHeader: false),
        'Ada,"""hi"", there"\nGrace,plain',
      );
      expect(
        markdownTableToCsv(
          '| Name | Score |\n| --- | --- |\n| Ada | 10 |\n',
          delimiter: ';',
        ),
        'Name;Score\nAda;10',
      );
      expect(
        markdownTableToCsv(
          '| Name | Score |\n| --- | --- |\n| Ada | 10 |\n',
          delimiter: '\t',
        ),
        'Name\tScore\nAda\t10',
      );
      expect(
        () => markdownTableToCsv(markdown, delimiter: '::'),
        throwsArgumentError,
      );
      expect(() => parseMarkdownTable('Hello world'), throwsFormatException);
      expect(
        () => parseMarkdownTable('| a | b |\n| --- |'),
        throwsFormatException,
      );
      expect(() => markdownTableToCsv('no table'), throwsFormatException);
    });
  });

  group('Data URI Codec', () {
    test('encodes Base64 and percent data URIs', () {
      expect(
        encodeDataUri('Hello world'),
        'data:text/plain;base64,SGVsbG8gd29ybGQ=',
      );
      expect(
        encodeDataUri('Hello world', base64: false),
        'data:text/plain,Hello%20world',
      );
      expect(
        encodeDataUri(
          'Café',
          mimeType: 'text/plain;charset=utf-8',
          base64: false,
        ),
        'data:text/plain;charset=utf-8,Caf%C3%A9',
      );
      expect(
        encodeDataUriBytes(const [
          0,
          1,
          2,
          255,
        ], mimeType: 'application/octet-stream'),
        'data:application/octet-stream;base64,AAEC/w==',
      );
      expect(
        encodeDataUriBytes(
          const [65, 66],
          mimeType: 'text/plain',
          base64: false,
        ),
        'data:text/plain,AB',
      );
      expect(() => encodeDataUri('x', mimeType: '  '), throwsArgumentError);
      expect(
        () => encodeDataUri('x', mimeType: 'text/plain,bad'),
        throwsArgumentError,
      );
    });

    test('decodes data URIs and rejects malformed input', () {
      final base64Result = decodeDataUri(
        'data:text/plain;charset=utf-8;base64,SGVsbG8=',
      );
      expect(base64Result.mimeType, 'text/plain');
      expect(base64Result.isBase64, isTrue);
      expect(utf8.decode(base64Result.bytes), 'Hello');

      final percentResult = decodeDataUri('data:text/plain,Hello%20World+plus');
      expect(percentResult.mimeType, 'text/plain');
      expect(percentResult.isBase64, isFalse);
      expect(utf8.decode(percentResult.bytes), 'Hello World+plus');

      final defaults = decodeDataUri('data:,Hello%20World');
      expect(defaults.mimeType, 'text/plain');
      expect(defaults.isBase64, isFalse);
      expect(utf8.decode(defaults.bytes), 'Hello World');

      final emptyMeta = decodeDataUri('data:;base64,SGVsbG8=');
      expect(emptyMeta.mimeType, 'text/plain');
      expect(utf8.decode(emptyMeta.bytes), 'Hello');

      expect(
        decodeDataUri('data:application/octet-stream;base64,AAEC/w==').bytes,
        [0, 1, 2, 255],
      );
      expect(decodeDataUriText('DATA:text/plain;base64,SGVs\nbG8='), 'Hello');
      expect(decodeDataUriText('data:text/plain,Café'), 'Café');
      const text = 'Hello Café\n';
      expect(decodeDataUriText(encodeDataUri(text)), text);
      expect(decodeDataUriText(encodeDataUri(text, base64: false)), text);

      expect(() => decodeDataUri(''), throwsFormatException);
      expect(() => decodeDataUri('text/plain'), throwsFormatException);
      expect(() => decodeDataUri('data:text/plain'), throwsFormatException);
      expect(() => decodeDataUri('data:text/plain,%ZZ'), throwsFormatException);
      expect(() => decodeDataUri('data:text/plain,%2'), throwsFormatException);
      expect(
        () => decodeDataUri('data:text/plain;base64,***'),
        throwsFormatException,
      );
      expect(
        () => decodeDataUriText('data:application/octet-stream;base64,/w=='),
        throwsFormatException,
      );
    });
  });

  group('Semantic Version Tool', () {
    test('parses and bumps semantic versions', () {
      final version = SemanticVersion.parse('1.2.3-alpha.1+build.5');
      expect(version.major, 1);
      expect(version.minor, 2);
      expect(version.patch, 3);
      expect(version.prerelease, 'alpha.1');
      expect(version.build, 'build.5');
      expect(version.toString(), '1.2.3-alpha.1+build.5');
      expect(version.nextMajor().toString(), '2.0.0');
      expect(version.nextMinor().toString(), '1.3.0');
      expect(version.nextPatch().toString(), '1.2.4');
      expect(version.nextMajor().prerelease, isEmpty);
      expect(version.nextMajor().build, isEmpty);
      expect(SemanticVersion.parse('0.0.0').toString(), '0.0.0');
      expect(
        SemanticVersion.parse('1.0.0+20130313144700').build,
        '20130313144700',
      );
      expect(SemanticVersion.parse('1.0.0-0a').prerelease, '0a');

      for (final invalid in [
        '',
        '1.2',
        '1.2.3.4',
        'v1.2.3',
        '01.2.3',
        '1.02.3',
        '1.2.03',
        '1.2.3-',
        '1.2.3+',
        '1.2.3-01',
        '1.2.3-alpha..1',
        '1.2.3+build+meta',
        '1.2.3-α',
      ]) {
        expect(
          () => SemanticVersion.parse(invalid),
          throwsFormatException,
          reason: invalid,
        );
      }
    });

    test('compares versions using semver precedence rules', () {
      final ordered = [
        '1.0.0-alpha',
        '1.0.0-alpha.1',
        '1.0.0-alpha.beta',
        '1.0.0-beta',
        '1.0.0-beta.2',
        '1.0.0-beta.11',
        '1.0.0-rc.1',
        '1.0.0',
        '1.0.1',
        '1.1.0',
        '2.0.0',
      ];
      for (var index = 0; index < ordered.length - 1; index++) {
        final first = SemanticVersion.parse(ordered[index]);
        final second = SemanticVersion.parse(ordered[index + 1]);
        expect(first.compareTo(second), lessThan(0), reason: ordered[index]);
        expect(second.compareTo(first), greaterThan(0));
        expect(first.compareTo(first), 0);
      }
      expect(
        SemanticVersion.parse(
          '1.0.0+001',
        ).compareTo(SemanticVersion.parse('1.0.0+20130313')),
        0,
      );
      expect(
        SemanticVersion.parse(
          '1.0.0-1',
        ).compareTo(SemanticVersion.parse('1.0.0-alpha')),
        lessThan(0),
      );
      expect(
        SemanticVersion.parse(
          '1.0.0-2',
        ).compareTo(SemanticVersion.parse('1.0.0-10')),
        lessThan(0),
      );
      expect(
        SemanticVersion.parse(
          '1.0.0-alpha.2',
        ).compareTo(SemanticVersion.parse('1.0.0-alpha.10')),
        lessThan(0),
      );
    });
  });

  group('cURL to Code Converter', () {
    test('tokenizes shell quoting, escapes, and continuations', () {
      expect(
        splitCurlTokens(
          "curl -X POST \\\n  'https://example.com/a b' \\\n  -H \"X-Test: a b\" -d '{\"a\":1}'",
        ),
        [
          'curl',
          '-X',
          'POST',
          'https://example.com/a b',
          '-H',
          'X-Test: a b',
          '-d',
          '{"a":1}',
        ],
      );
      expect(splitCurlTokens(r'curl "a \"b\""'), ['curl', 'a "b"']);
      expect(splitCurlTokens('curl --data "line1\\\nline2"'), [
        'curl',
        '--data',
        'line1line2',
      ]);
      expect(
        () => splitCurlTokens("curl 'unterminated"),
        throwsFormatException,
      );
    });

    test('parses common curl flags into requests', () {
      final post = parseCurlCommand(
        "curl -X POST https://api.example.com/items -H 'Content-Type: application/json' -H \"X-Token: abc 123\" -d '{\"name\":\"Ada\"}'",
      );
      expect(post.method, 'POST');
      expect(post.url, 'https://api.example.com/items');
      expect(post.headers['Content-Type'], 'application/json');
      expect(post.headers['X-Token'], 'abc 123');
      expect(post.body, '{"name":"Ada"}');

      final get = parseCurlCommand(
        "curl -A 'MyAgent/1.0' -b 'a=1' -b 'b=2' -e https://ref.example https://example.com/data",
      );
      expect(get.method, 'GET');
      expect(get.headers['User-Agent'], 'MyAgent/1.0');
      expect(get.headers['Cookie'], 'a=1; b=2');
      expect(get.headers['Referer'], 'https://ref.example');
      expect(get.body, isEmpty);

      final auth = parseCurlCommand(
        'curl -u alice:secret https://example.com/private',
      );
      expect(auth.headers['Authorization'], 'Basic YWxpY2U6c2VjcmV0');

      final form = parseCurlCommand(
        "curl https://example.com/form -d 'a=1' --data-raw 'b=2'",
      );
      expect(form.method, 'POST');
      expect(form.body, 'a=1&b=2');

      final json = parseCurlCommand(
        "curl --json '{\"ok\":true}' https://example.com/api",
      );
      expect(json.method, 'POST');
      expect(json.headers['Content-Type'], 'application/json');
      expect(json.headers['Accept'], 'application/json');
      expect(json.body, '{"ok":true}');

      final getData = parseCurlCommand(
        "curl -G https://example.com/search -d 'q=hello' -d 'page=2'",
      );
      expect(getData.method, 'GET');
      expect(getData.url, 'https://example.com/search?q=hello&page=2');
      expect(getData.body, isEmpty);

      final getAfterData = parseCurlCommand(
        "curl -d 'q=hello' -G https://example.com/search",
      );
      expect(getAfterData.url, 'https://example.com/search?q=hello');

      final put = parseCurlCommand(
        "curl --request=PUT --url=https://example.com/item/1 --data-binary 'x'",
      );
      expect(put.method, 'PUT');
      expect(put.url, 'https://example.com/item/1');
      expect(put.body, 'x');

      final skipped = parseCurlCommand(
        'curl -sL --compressed -m 10 https://example.com',
      );
      expect(skipped.method, 'GET');
      expect(skipped.url, 'https://example.com');

      final pathCurl = parseCurlCommand('/usr/bin/curl https://example.com');
      expect(pathCurl.url, 'https://example.com');

      final head = parseCurlCommand('curl -I https://example.com');
      expect(head.method, 'HEAD');
    });

    test('rejects invalid and unsupported curl commands', () {
      expect(() => parseCurlCommand(''), throwsFormatException);
      expect(
        () => parseCurlCommand('wget https://example.com'),
        throwsFormatException,
      );
      expect(
        () => parseCurlCommand("curl -H 'BadHeader' https://example.com"),
        throwsFormatException,
      );
      expect(() => parseCurlCommand('curl -X'), throwsFormatException);
      expect(() => parseCurlCommand('curl -H "X: 1"'), throwsFormatException);
      expect(
        () => parseCurlCommand('curl ftp://example.com'),
        throwsFormatException,
      );
      expect(
        () => parseCurlCommand('curl -F a=b https://example.com'),
        throwsFormatException,
      );
      expect(
        () => parseCurlCommand('curl --no-such-flag https://example.com'),
        throwsFormatException,
      );
      expect(
        () => parseCurlCommand('curl https://a.com https://b.com'),
        throwsFormatException,
      );
    });

    test('generates JavaScript, Python, Dart, and Go client code', () {
      const command =
          "curl -X POST https://api.example.com/items -H 'Content-Type: application/json' -d '{\"name\":\"Ada\",\"price\":5}'";
      final request = parseCurlCommand(command);

      final js = generateCurlCode(request, CurlTarget.javascriptFetch);
      expect(js, contains('fetch("https://api.example.com/items"'));
      expect(js, contains('method: "POST"'));
      expect(js, contains('"Content-Type": "application/json"'));
      expect(js, contains(r'body: "{\"name\":\"Ada\",\"price\":5}"'));
      expect(js, contains('console.log(text)'));

      final py = generateCurlCode(request, CurlTarget.pythonRequests);
      expect(py, contains('import requests'));
      expect(py, contains('"Content-Type": "application/json"'));
      expect(
        py,
        contains(
          'response = requests.request("POST", url, headers=headers, data=payload)',
        ),
      );

      final dart = generateCurlCode(request, CurlTarget.dartHttp);
      expect(dart, contains("import 'package:http/http.dart' as http;"));
      expect(
        dart,
        contains(
          'http.Request("POST", Uri.parse("https://api.example.com/items"))',
        ),
      );
      expect(dart, contains('request.headers.addAll({'));
      expect(dart, contains('request.body = '));
      expect(dart, contains('http.Response.fromStream'));

      final go = generateCurlCode(request, CurlTarget.goNetHttp);
      expect(go, contains('package main'));
      expect(
        go,
        contains(
          'http.NewRequest("POST", "https://api.example.com/items", strings.NewReader(',
        ),
      );
      expect(
        go,
        contains('req.Header.Set("Content-Type", "application/json")'),
      );
      expect(go, contains('"strings"'));

      final getGo = generateCurlCode(
        parseCurlCommand('curl https://example.com'),
        CurlTarget.goNetHttp,
      );
      expect(
        getGo,
        contains('http.NewRequest("GET", "https://example.com", nil)'),
      );
      expect(getGo, isNot(contains('"strings"')));

      final special = parseCurlCommand(
        r"curl -d 'cost=$5' https://example.com",
      );
      final specialDart = generateCurlCode(special, CurlTarget.dartHttp);
      expect(specialDart, contains(r'request.body = "cost=\$5";'));
    });
  });

  group('Image Sharpen', () {
    test('sharpens contrast while preserving uniform areas and alpha', () {
      final uniform = img.Image(width: 5, height: 5);
      img.fill(uniform, color: img.ColorRgb8(100, 100, 100));
      final unchanged = ImageSharpen.apply(uniform, amount: 1.0);
      expect(unchanged.getPixel(2, 2).r.toInt(), 100);
      expect(unchanged.getPixel(0, 0).r.toInt(), 100);

      final bright = img.Image(width: 3, height: 3);
      img.fill(bright, color: img.ColorRgb8(100, 100, 100));
      bright.setPixelRgb(1, 1, 200, 200, 200);
      final brightSharp = ImageSharpen.apply(bright, amount: 1.0);
      expect(brightSharp.getPixel(1, 1).r.toInt(), 255);

      final dark = img.Image(width: 3, height: 3);
      img.fill(dark, color: img.ColorRgb8(200, 200, 200));
      dark.setPixelRgb(1, 1, 100, 100, 100);
      final darkSharp = ImageSharpen.apply(dark, amount: 1.0);
      expect(darkSharp.getPixel(1, 1).r.toInt(), 0);

      final zero = ImageSharpen.apply(bright, amount: 0);
      expect(zero.getPixel(1, 1).r.toInt(), 200);

      final alpha = img.Image(width: 2, height: 1, numChannels: 4);
      alpha.setPixelRgba(0, 0, 100, 100, 100, 0);
      alpha.setPixelRgba(1, 0, 100, 100, 100, 128);
      final alphaSharp = ImageSharpen.apply(alpha, amount: 1.0);
      expect(alphaSharp.getPixel(0, 0).a.toInt(), 0);
      expect(alphaSharp.getPixel(1, 0).a.toInt(), 128);
    });

    test('processes bytes and validates input', () {
      final image = img.Image(width: 3, height: 3);
      img.fill(image, color: img.ColorRgb8(100, 100, 100));
      image.setPixelRgb(1, 1, 200, 200, 200);
      final bytes = Uint8List.fromList(img.encodePng(image));
      final png = ImageSharpen.applyBytes(bytes, amount: 1.0);
      final decoded = img.decodeImage(png)!;
      expect(decoded.getPixel(1, 1).r.toInt(), 255);
      final jpg = ImageSharpen.applyBytes(bytes, outputFormat: 'jpg');
      expect(img.decodeImage(jpg), isNotNull);
      expect(
        () => ImageSharpen.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(() => ImageSharpen.apply(image, amount: -1), throwsArgumentError);
      expect(() => ImageSharpen.apply(image, amount: 4), throwsArgumentError);
      expect(
        () => ImageSharpen.apply(image, amount: double.nan),
        throwsArgumentError,
      );
    });
  });

  group('Week Number Calculator', () {
    test('computes ISO weeks, ranges, and calendar facts', () {
      final newYear = weekInfoFor(DateTime.utc(2021, 1, 1));
      expect(newYear.isoWeekYear, 2020);
      expect(newYear.isoWeekNumber, 53);
      expect(newYear.isoWeekday, 5);
      expect(newYear.weekdayName, 'Friday');
      expect(newYear.dayOfYear, 1);
      expect(newYear.daysInYear, 365);
      expect(newYear.daysRemainingInYear, 364);
      expect(newYear.quarter, 1);
      expect(newYear.daysInMonth, 31);
      expect(newYear.isLeapYear, isFalse);
      expect(newYear.weekStart, DateTime.utc(2020, 12, 28));
      expect(newYear.weekEnd, DateTime.utc(2021, 1, 3));

      final rollover = weekInfoFor(DateTime.utc(2024, 12, 30));
      expect(rollover.isoWeekYear, 2025);
      expect(rollover.isoWeekNumber, 1);
      expect(rollover.isoWeekday, 1);
      expect(rollover.weekdayName, 'Monday');
      expect(rollover.dayOfYear, 365);
      expect(rollover.daysInYear, 366);
      expect(rollover.daysRemainingInYear, 1);
      expect(rollover.quarter, 4);
      expect(rollover.weekStart, DateTime.utc(2024, 12, 30));
      expect(rollover.weekEnd, DateTime.utc(2025, 1, 5));
      expect(rollover.isLeapYear, isTrue);

      final leapDay = weekInfoFor(DateTime.utc(2024, 2, 29));
      expect(leapDay.isoWeekYear, 2024);
      expect(leapDay.isoWeekNumber, 9);
      expect(leapDay.isoWeekday, 4);
      expect(leapDay.weekdayName, 'Thursday');
      expect(leapDay.dayOfYear, 60);
      expect(leapDay.daysInYear, 366);
      expect(leapDay.daysRemainingInYear, 306);
      expect(leapDay.quarter, 1);
      expect(leapDay.daysInMonth, 29);
      expect(leapDay.isLeapYear, isTrue);

      final first2023 = weekInfoFor(DateTime.utc(2023, 1, 1));
      expect(first2023.isoWeekYear, 2022);
      expect(first2023.isoWeekNumber, 52);
      expect(first2023.isoWeekday, 7);
      expect(weekInfoFor(DateTime.utc(2020, 12, 31)).isoWeekNumber, 53);
      expect(weekInfoFor(DateTime.utc(1900, 2, 28)).isLeapYear, isFalse);
      expect(weekInfoFor(DateTime.utc(2000, 2, 29)).isLeapYear, isTrue);
      expect(weekInfoFor(DateTime.utc(2100, 2, 28)).isLeapYear, isFalse);
      expect(weekInfoFor(DateTime.utc(2400, 2, 29)).isLeapYear, isTrue);
    });
  });

  group('Vigenère Cipher', () {
    test('encrypts and decrypts while preserving case and symbols', () {
      expect(vigenereTransform('ATTACKATDAWN', 'LEMON'), 'LXFOPVEFRNHR');
      expect(
        vigenereTransform('LXFOPVEFRNHR', 'LEMON', decrypt: true),
        'ATTACKATDAWN',
      );
      expect(vigenereTransform('Attack at dawn!', 'LEMON'), 'Lxfopv ef rnhr!');
      expect(
        vigenereTransform('Lxfopv ef rnhr!', 'lemon', decrypt: true),
        'Attack at dawn!',
      );
      expect(vigenereTransform('ab-cd', 'B'), 'bc-de');
      expect(vigenereTransform('123!', 'LEMON'), '123!');
      expect(vigenereTransform('', 'LEMON'), '');
      expect(() => vigenereTransform('abc', ''), throwsArgumentError);
      expect(() => vigenereTransform('abc', ' '), throwsArgumentError);
      expect(() => vigenereTransform('abc', 'A1'), throwsArgumentError);
      expect(() => vigenereTransform('abc', 'é'), throwsArgumentError);
    });
  });

  group('MP3 tools', () {
    Uint8List frame({
      int marker = 0,
      int bitrateIndex = 8,
      int sampleRateIndex = 2,
      int channelMode = 3,
    }) {
      const headerVersion = 0xE3;
      final b2 = (bitrateIndex << 4) | (sampleRateIndex << 2);
      final b3 = channelMode << 6;
      const bitrates = [
        0,
        8,
        16,
        24,
        32,
        40,
        48,
        56,
        64,
        80,
        96,
        112,
        128,
        144,
        160,
        0,
      ];
      final frameLength = 72 * bitrates[bitrateIndex] * 1000 ~/ 8000;
      final bytes = Uint8List(frameLength);
      bytes.setRange(0, 4, [0xFF, headerVersion, b2, b3]);
      if (marker != 0) bytes[4] = marker;
      return bytes;
    }

    Uint8List joinFrames(List<Uint8List> frames) {
      final builder = BytesBuilder();
      for (final item in frames) {
        builder.add(item);
      }
      return builder.toBytes();
    }

    Uint8List id3v2Tag() =>
        Uint8List.fromList([0x49, 0x44, 0x33, 3, 0, 0, 0, 0, 0, 4, 1, 2, 3, 4]);

    Uint8List id3v1Tag() {
      final tag = Uint8List(128);
      tag.setRange(0, 3, ascii.encode('TAG'));
      return tag;
    }

    test('parses frames and reports audio info', () {
      final data = joinFrames([
        frame(marker: 1),
        frame(marker: 2),
        frame(marker: 3),
      ]);
      final parsed = parseMp3(data);
      expect(parsed.frames, hasLength(3));
      expect(parsed.frames.first.length, 576);
      expect(parsed.frames.first.samplesPerFrame, 576);
      expect(parsed.audioStart, 0);
      expect(parsed.id3v2Size, 0);
      expect(parsed.hasId3v1, isFalse);
      expect(parsed.hasVbrHeader, isFalse);
      expect(parsed.durationSeconds, closeTo(0.216, 1e-9));

      final info = inspectMp3(data);
      expect(info.fileSizeBytes, 1728);
      expect(info.frameCount, 3);
      expect(info.durationSeconds, closeTo(0.216, 1e-9));
      expect(info.durationLabel, '00:00.216');
      expect(info.averageBitrateKbps, closeTo(64, 0.01));
      expect(info.constantBitrateKbps, 64);
      expect(info.isVbr, isFalse);
      expect(info.bitrateLabel, '64 kbps');
      expect(info.sampleRate, 8000);
      expect(info.channels, 1);
      expect(info.version, Mp3Version.mpeg25);
      expect(info.version.label, 'MPEG-2.5');
      expect(info.hasId3v2, isFalse);
      expect(info.hasId3v1, isFalse);
      expect(info.hasVbrHeader, isFalse);
    });

    test('detects ID3 tags and strips them without touching frames', () {
      final frames = [frame(marker: 1), frame(marker: 2), frame(marker: 3)];
      final audio = joinFrames(frames);
      final data = joinFrames([id3v2Tag(), audio, id3v1Tag()]);
      final parsed = parseMp3(data);
      expect(parsed.frames, hasLength(3));
      expect(parsed.id3v2Size, 14);
      expect(parsed.hasId3v1, isTrue);
      expect(parsed.durationSeconds, closeTo(0.216, 1e-9));

      final info = inspectMp3(data);
      expect(info.fileSizeBytes, 14 + 1728 + 128);
      expect(info.hasId3v2, isTrue);
      expect(info.id3v2Size, 14);
      expect(info.hasId3v1, isTrue);

      final stripped = stripMp3Tags(data);
      expect(stripped, audio);
      final strippedInfo = inspectMp3(stripped);
      expect(strippedInfo.hasId3v2, isFalse);
      expect(strippedInfo.hasId3v1, isFalse);
      expect(strippedInfo.frameCount, 3);
    });

    test('skips VBR headers and detects mixed bitrates', () {
      final infoFrame = frame();
      infoFrame.setRange(4, 8, ascii.encode('Xing'));
      final withVbr = joinFrames([
        infoFrame,
        frame(marker: 1),
        frame(marker: 2),
      ]);
      final parsed = parseMp3(withVbr);
      expect(parsed.hasVbrHeader, isTrue);
      expect(parsed.frames, hasLength(2));
      expect(parsed.durationSeconds, closeTo(0.144, 1e-9));
      expect(inspectMp3(withVbr).hasVbrHeader, isTrue);

      final mixed = joinFrames([
        frame(marker: 1, bitrateIndex: 8),
        frame(marker: 2, bitrateIndex: 9),
      ]);
      final mixedInfo = inspectMp3(mixed);
      expect(mixedInfo.frameCount, 2);
      expect(mixedInfo.durationSeconds, closeTo(0.144, 1e-9));
      expect(mixedInfo.constantBitrateKbps, isNull);
      expect(mixedInfo.isVbr, isTrue);
      expect(mixedInfo.averageBitrateKbps, closeTo(72, 0.01));
      expect(mixedInfo.bitrateLabel, startsWith('VBR'));
    });

    test('cuts frame-aligned ranges and preserves ID3v2', () {
      final audio = joinFrames([
        for (var index = 1; index <= 6; index++) frame(marker: index),
      ]);
      final data = joinFrames([id3v2Tag(), audio, id3v1Tag()]);
      final cut = cutMp3(data, startSeconds: 0.072, endSeconds: 0.216);
      expect(cut.length, 14 + 2 * 576);
      final parsed = parseMp3(cut);
      expect(parsed.frames, hasLength(2));
      expect(parsed.id3v2Size, 14);
      expect(parsed.hasId3v1, isFalse);
      expect(cut[14 + 4], 2);
      expect(cut[14 + 576 + 4], 3);
      expect(parsed.durationSeconds, closeTo(0.144, 1e-9));

      final clamped = cutMp3(data, startSeconds: 0, endSeconds: 99);
      expect(parseMp3(clamped).frames, hasLength(6));

      expect(
        () => cutMp3(data, startSeconds: -1, endSeconds: 1),
        throwsArgumentError,
      );
      expect(
        () => cutMp3(data, startSeconds: 0.2, endSeconds: 0.2),
        throwsArgumentError,
      );
      expect(
        () => cutMp3(data, startSeconds: 5, endSeconds: 6),
        throwsArgumentError,
      );
      expect(
        () => cutMp3(data, startSeconds: double.nan, endSeconds: 1),
        throwsArgumentError,
      );
      expect(
        () => cutMp3(data, startSeconds: 0, endSeconds: double.infinity),
        throwsArgumentError,
      );
    });

    test('merges frames in order and keeps the first ID3v2 tag', () {
      final first = joinFrames([
        id3v2Tag(),
        frame(marker: 1),
        frame(marker: 2),
        id3v1Tag(),
      ]);
      final second = joinFrames([frame(marker: 3), frame(marker: 4)]);
      final merged = mergeMp3([first, second]);
      expect(merged.length, 14 + 4 * 576);
      final parsed = parseMp3(merged);
      expect(parsed.frames, hasLength(4));
      expect(parsed.id3v2Size, 14);
      expect(parsed.hasId3v1, isFalse);
      for (var index = 0; index < 4; index++) {
        expect(merged[14 + index * 576 + 4], index + 1);
      }

      final fromSecond = mergeMp3([second, first]);
      expect(parseMp3(fromSecond).id3v2Size, 14);
      expect(fromSecond.sublist(0, 3), ascii.encode('ID3'));

      expect(() => mergeMp3([first]), throwsArgumentError);
      expect(() => mergeMp3([]), throwsArgumentError);
    });

    test('splits into segments with ID3v2 on each part', () {
      final audio = joinFrames([
        for (var index = 1; index <= 5; index++) frame(marker: index),
      ]);
      final data = joinFrames([id3v2Tag(), audio, id3v1Tag()]);
      final parts = splitMp3(data, segmentSeconds: 0.144);
      expect(parts, hasLength(3));
      expect(parseMp3(parts[0]).frames, hasLength(2));
      expect(parseMp3(parts[1]).frames, hasLength(2));
      expect(parseMp3(parts[2]).frames, hasLength(1));
      for (final part in parts) {
        expect(inspectMp3(part).id3v2Size, 14);
        expect(inspectMp3(part).hasId3v1, isFalse);
      }
      expect(parts[0][14 + 4], 1);
      expect(parts[1][14 + 4], 3);
      expect(parts[2][14 + 4], 5);

      final singleFrameParts = splitMp3(data, segmentSeconds: 0.072);
      expect(singleFrameParts, hasLength(5));
      expect(splitMp3(data, segmentSeconds: 10), hasLength(1));

      expect(() => splitMp3(data, segmentSeconds: 0), throwsArgumentError);
      expect(() => splitMp3(data, segmentSeconds: -1), throwsArgumentError);
      expect(
        () => splitMp3(data, segmentSeconds: double.nan),
        throwsArgumentError,
      );
      expect(
        () => splitMp3(data, segmentSeconds: double.infinity),
        throwsArgumentError,
      );
    });

    test('parses and formats MP3 timestamps', () {
      expect(parseMp3Time('0'), 0);
      expect(parseMp3Time('60'), 60);
      expect(parseMp3Time('1.5'), 1.5);
      expect(parseMp3Time('1:30'), 90);
      expect(parseMp3Time(' 2:05 '), 125);
      expect(parseMp3Time('1:30.25'), 90.25);
      expect(parseMp3Time('01:02:03.5'), 3723.5);
      for (final bad in [
        '',
        ' ',
        'abc',
        '-1',
        '1:60',
        '1:60:00',
        '1:2:3:4',
        'NaN',
        'Infinity',
      ]) {
        expect(() => parseMp3Time(bad), throwsFormatException, reason: bad);
      }

      expect(formatMp3Duration(0), '00:00.000');
      expect(formatMp3Duration(0.072), '00:00.072');
      expect(formatMp3Duration(59.9999), '01:00.000');
      expect(formatMp3Duration(3723.5), '01:02:03.500');
      expect(formatMp3Duration(3723.5, includeMilliseconds: false), '01:02:03');
      expect(formatMp3Duration(-5), '00:00.000');
      expect(formatMp3Duration(double.nan), '00:00.000');
    });

    test('rejects empty, invalid, and non-MP3 data', () {
      expect(() => parseMp3(Uint8List(0)), throwsFormatException);
      expect(
        () => parseMp3(Uint8List.fromList([1, 2, 3, 4, 5])),
        throwsFormatException,
      );
      final layer2 = Uint8List.fromList([0xFF, 0xE5, 0x88, 0xC0]);
      expect(() => parseMp3(layer2), throwsFormatException);
      final badId3 = Uint8List.fromList([
        0x49,
        0x44,
        0x33,
        3,
        0,
        0,
        0x7F,
        0x7F,
        0x7F,
        0x7F,
      ]);
      expect(() => parseMp3(badId3), throwsFormatException);
    });
  });

  group('MP3 ID3 tags and cover art', () {
    Uint8List frame({int marker = 0}) {
      final bytes = Uint8List(576);
      bytes.setRange(0, 4, [0xFF, 0xE3, 0x88, 0xC0]);
      if (marker != 0) bytes[4] = marker;
      return bytes;
    }

    Uint8List joinBytes(List<List<int>> parts) {
      final builder = BytesBuilder();
      for (final part in parts) {
        builder.add(part);
      }
      return builder.toBytes();
    }

    List<int> synchsafe(int value) => [
      (value >> 21) & 0x7F,
      (value >> 14) & 0x7F,
      (value >> 7) & 0x7F,
      value & 0x7F,
    ];

    Uint8List buildTag(
      int major,
      List<({String id, List<int> payload})> frames,
    ) {
      final body = BytesBuilder();
      for (final frame in frames) {
        body.add(ascii.encode(frame.id));
        final size = frame.payload.length;
        if (major == 2) {
          body.add([(size >> 16) & 0xFF, (size >> 8) & 0xFF, size & 0xFF]);
        } else {
          body.add(
            major == 4
                ? synchsafe(size)
                : [
                    (size >> 24) & 0xFF,
                    (size >> 16) & 0xFF,
                    (size >> 8) & 0xFF,
                    size & 0xFF,
                  ],
          );
          body.add([0, 0]);
        }
        body.add(frame.payload);
      }
      final bodyBytes = body.toBytes();
      return Uint8List.fromList([
        0x49,
        0x44,
        0x33,
        major,
        0,
        0,
        ...synchsafe(bodyBytes.length),
        ...bodyBytes,
      ]);
    }

    List<int> latinText(String value) => [0, ...latin1.encode(value)];

    Uint8List id3v1Tag() {
      final tag = Uint8List(128);
      tag.setRange(0, 3, ascii.encode('TAG'));
      return tag;
    }

    test(
      'reads and writes text tags while preserving audio and unknown frames',
      () {
        final audio = joinBytes([frame(marker: 1), frame(marker: 2)]);
        final oldTag = buildTag(3, [
          (id: 'TIT2', payload: latinText('Old Title')),
          (id: 'TXXX', payload: latinText('keepme')),
        ]);
        final input = joinBytes([oldTag, audio, id3v1Tag()]);
        final original = readMp3Tags(input);
        expect(original.title, 'Old Title');
        expect(original.artist, isEmpty);
        expect(original.hasCover, isFalse);

        final updated = writeMp3Tags(
          input,
          const Mp3TagData(
            title: 'New Title',
            artist: 'Artist',
            album: 'Album',
            albumArtist: 'Album Artist',
            composer: 'Composer',
            genre: 'Rock',
            year: '2025',
            track: '2/12',
            comment: 'A comment',
          ),
        );
        final reread = readMp3Tags(updated);
        expect(reread.title, 'New Title');
        expect(reread.artist, 'Artist');
        expect(reread.album, 'Album');
        expect(reread.albumArtist, 'Album Artist');
        expect(reread.composer, 'Composer');
        expect(reread.genre, 'Rock');
        expect(reread.year, '2025');
        expect(reread.track, '2/12');
        expect(reread.comment, 'A comment');
        expect(parseId3Tag(updated)!.versionMajor, 3);
        expect(parseMp3(updated).frames, hasLength(2));
        expect(parseMp3(updated).hasId3v1, isFalse);
        expect(stripMp3Tags(updated), audio);
        expect(
          latin1.decode(updated, allowInvalid: true).contains('keepme'),
          isTrue,
        );

        final cleared = writeMp3Tags(updated, const Mp3TagData(artist: 'Only'));
        final clearedTags = readMp3Tags(cleared);
        expect(clearedTags.title, isEmpty);
        expect(clearedTags.artist, 'Only');
        expect(clearedTags.album, isEmpty);
        expect(clearedTags.comment, isEmpty);
        expect(
          latin1.decode(cleared, allowInvalid: true).contains('keepme'),
          isTrue,
        );

        final removedAll = writeMp3Tags(cleared, const Mp3TagData());
        final tagOnlyUnknown = parseId3Tag(removedAll)!;
        expect(tagOnlyUnknown.frames.map((frame) => frame.id), ['TXXX']);
        expect(readMp3Tags(removedAll).title, isEmpty);
        expect(readMp3Tags(removedAll).artist, isEmpty);
        expect(stripMp3Tags(removedAll), audio);
        expect(writeMp3Tags(audio, const Mp3TagData()), audio);
      },
    );

    test('round-trips Latin-1 and UTF-16 text values', () {
      final audio = joinBytes([frame(marker: 7)]);
      final tagged = writeMp3Tags(
        audio,
        const Mp3TagData(
          title: 'Café',
          artist: '日本語 🎵',
          comment: 'Comment 日本語',
        ),
      );
      final tags = readMp3Tags(tagged);
      expect(tags.title, 'Café');
      expect(tags.artist, '日本語 🎵');
      expect(tags.comment, 'Comment 日本語');
      expect(parseMp3(tagged).frames, hasLength(1));
    });

    test('extracts, embeds, replaces, and removes cover art', () {
      final audio = joinBytes([frame(marker: 1), frame(marker: 2)]);
      final base = writeMp3Tags(
        audio,
        const Mp3TagData(title: 'Song', artist: 'Artist'),
      );
      final jpeg = Uint8List.fromList([
        0xFF,
        0xD8,
        0xFF,
        0xE0,
        ...latin1.encode('fake-jpeg'),
      ]);
      final png = Uint8List.fromList([
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
        ...latin1.encode('fake-png'),
      ]);
      expect(detectImageMimeType(jpeg), 'image/jpeg');
      expect(detectImageMimeType(png), 'image/png');
      expect(detectImageMimeType(Uint8List.fromList([1, 2, 3])), isNull);

      final embedded = embedMp3CoverArt(base, jpeg, mimeType: 'image/jpeg');
      final cover = extractMp3CoverArt(embedded)!;
      expect(cover.bytes, jpeg);
      expect(cover.mimeType, 'image/jpeg');
      expect(cover.pictureType, 3);
      expect(cover.description, isEmpty);
      final embeddedTags = readMp3Tags(embedded);
      expect(embeddedTags.title, 'Song');
      expect(embeddedTags.artist, 'Artist');
      expect(embeddedTags.coverBytes, jpeg);
      expect(parseMp3(embedded).frames, hasLength(2));

      final edited = writeMp3Tags(embedded, const Mp3TagData(title: 'Edited'));
      expect(extractMp3CoverArt(edited)!.bytes, jpeg);
      expect(readMp3Tags(edited).title, 'Edited');

      final replaced = embedMp3CoverArt(
        edited,
        png,
        mimeType: 'image/png',
        description: 'Front 日本',
      );
      final newCover = extractMp3CoverArt(replaced)!;
      expect(newCover.bytes, png);
      expect(newCover.mimeType, 'image/png');
      expect(newCover.description, 'Front 日本');
      expect(readMp3Tags(replaced).title, 'Edited');
      expect(readMp3Tags(replaced).coverBytes, png);

      final removed = removeMp3CoverArt(replaced);
      expect(extractMp3CoverArt(removed), isNull);
      expect(readMp3Tags(removed).title, 'Edited');
      expect(readMp3Tags(removed).hasCover, isFalse);
      expect(parseMp3(removed).frames, hasLength(2));

      expect(
        () => embedMp3CoverArt(replaced, Uint8List(0), mimeType: 'image/png'),
        throwsArgumentError,
      );
      expect(
        () => embedMp3CoverArt(replaced, png, mimeType: 'text/plain'),
        throwsArgumentError,
      );
    });

    test('reads ID3v2.4 and ID3v2.2 tags and converts them to v2.3', () {
      final audio = joinBytes([frame(marker: 1)]);
      final v24 = buildTag(4, [
        (id: 'TIT2', payload: latinText('Version 4')),
        (id: 'TDRC', payload: latinText('2024-05-06')),
      ]);
      final v24File = joinBytes([v24, audio]);
      final v24Tags = readMp3Tags(v24File);
      expect(v24Tags.title, 'Version 4');
      expect(v24Tags.year, '2024');
      final converted = writeMp3Tags(
        v24File,
        const Mp3TagData(title: 'Converted', artist: 'A'),
      );
      expect(parseId3Tag(converted)!.versionMajor, 3);
      expect(readMp3Tags(converted).title, 'Converted');

      final v22 = buildTag(2, [
        (id: 'TT2', payload: latinText('Old Tag')),
        (id: 'TP1', payload: latinText('Old Artist')),
      ]);
      final v22Tags = readMp3Tags(joinBytes([v22, audio]));
      expect(v22Tags.title, 'Old Tag');
      expect(v22Tags.artist, 'Old Artist');
    });

    test('rejects malformed ID3 tags', () {
      expect(readMp3Tags(Uint8List(0)), isA<Mp3TagData>());
      final badTag = Uint8List.fromList([
        0x49,
        0x44,
        0x33,
        3,
        0,
        0,
        0x7F,
        0x7F,
        0x7F,
        0x7F,
      ]);
      expect(() => parseId3Tag(badTag), throwsFormatException);
      final badVersion = Uint8List.fromList([
        0x49,
        0x44,
        0x33,
        5,
        0,
        0,
        0,
        0,
        0,
        0,
      ]);
      expect(() => parseId3Tag(badVersion), throwsFormatException);
    });
  });

  group('WAV tools', () {
    List<int> u16(int value) => [value & 0xFF, (value >> 8) & 0xFF];
    List<int> u32(int value) => [
      value & 0xFF,
      (value >> 8) & 0xFF,
      (value >> 16) & 0xFF,
      (value >> 24) & 0xFF,
    ];

    Uint8List buildWav({
      int sampleRate = 1000,
      int channels = 1,
      int bits = 16,
      int formatTag = 1,
      required List<int> data,
    }) {
      final blockAlign = channels * (bits ~/ 8);
      final byteRate = sampleRate * blockAlign;
      final fmt = [
        ...u16(formatTag),
        ...u16(channels),
        ...u32(sampleRate),
        ...u32(byteRate),
        ...u16(blockAlign),
        ...u16(bits),
      ];
      final builder = BytesBuilder();
      builder.add(ascii.encode('RIFF'));
      builder.add(
        u32(4 + 8 + fmt.length + 8 + data.length + (data.length.isOdd ? 1 : 0)),
      );
      builder.add(ascii.encode('WAVE'));
      builder.add(ascii.encode('fmt '));
      builder.add(u32(fmt.length));
      builder.add(fmt);
      builder.add(ascii.encode('data'));
      builder.add(u32(data.length));
      builder.add(data);
      if (data.length.isOdd) builder.addByte(0);
      return builder.toBytes();
    }

    List<int> pcm16(int frames) => [
      for (var index = 0; index < frames; index++) ...[
        index & 0xFF,
        (index >> 8) & 0xFF,
      ],
    ];

    test('inspects PCM, stereo 24-bit, 8-bit odd, and float WAV files', () {
      final mono = inspectWav(buildWav(data: pcm16(1000)));
      expect(mono.channels, 1);
      expect(mono.sampleRate, 1000);
      expect(mono.bitsPerSample, 16);
      expect(mono.blockAlign, 2);
      expect(mono.byteRate, 2000);
      expect(mono.frameCount, 1000);
      expect(mono.durationSeconds, closeTo(1.0, 1e-12));
      expect(mono.durationLabel, '00:01.000');
      expect(mono.formatName, 'PCM');
      expect(mono.formatLabel, '16-bit PCM');
      expect(mono.channelLabel, 'Mono');
      expect(mono.bitrateLabel, '16 kbps');
      expect(mono.dataSizeBytes, 2000);
      expect(mono.fileSizeBytes, 2044);

      final stereoData = List<int>.generate(60, (index) => index);
      final stereo = inspectWav(
        buildWav(channels: 2, bits: 24, data: stereoData),
      );
      expect(stereo.channels, 2);
      expect(stereo.bitsPerSample, 24);
      expect(stereo.blockAlign, 6);
      expect(stereo.frameCount, 10);
      expect(stereo.durationSeconds, closeTo(0.01, 1e-12));
      expect(stereo.channelLabel, 'Stereo');
      expect(stereo.byteRate, 6000);
      expect(stereo.bitrateLabel, '48 kbps');
      expect(stereo.dataSizeBytes, 60);

      final odd = inspectWav(buildWav(bits: 8, data: const [1, 2, 3]));
      expect(odd.frameCount, 3);
      expect(odd.durationSeconds, closeTo(0.003, 1e-12));
      expect(odd.formatLabel, '8-bit PCM');
      expect(odd.bitrateLabel, '8 kbps');

      final floatWav = inspectWav(
        buildWav(
          sampleRate: 48000,
          bits: 32,
          formatTag: 3,
          data: List<int>.filled(8, 0),
        ),
      );
      expect(floatWav.formatName, 'IEEE Float');
      expect(floatWav.formatLabel, '32-bit IEEE Float');
      expect(floatWav.frameCount, 2);
      expect(floatWav.durationSeconds, closeTo(2 / 48000, 1e-12));
    });

    test('cuts WAV files at sample boundaries', () {
      final data = pcm16(1000);
      final input = buildWav(data: data);
      final cut = cutWav(input, startSeconds: 0.1, endSeconds: 0.3);
      final info = inspectWav(cut);
      expect(info.frameCount, 200);
      expect(info.durationSeconds, closeTo(0.2, 1e-12));
      expect(info.fileSizeBytes, 44 + 400);
      expect(cut.sublist(44), data.sublist(200, 600));

      final single = cutWav(input, startSeconds: 0.1005, endSeconds: 0.1006);
      expect(inspectWav(single).frameCount, 1);
      expect(single.sublist(44), data.sublist(200, 202));

      final full = cutWav(input, startSeconds: 0, endSeconds: 99);
      expect(inspectWav(full).frameCount, 1000);
      expect(full.sublist(44), data);

      expect(
        () => cutWav(input, startSeconds: -1, endSeconds: 1),
        throwsArgumentError,
      );
      expect(
        () => cutWav(input, startSeconds: 0.5, endSeconds: 0.5),
        throwsArgumentError,
      );
      expect(
        () => cutWav(input, startSeconds: 5, endSeconds: 6),
        throwsArgumentError,
      );
      expect(
        () => cutWav(input, startSeconds: double.nan, endSeconds: 1),
        throwsArgumentError,
      );
      final empty = buildWav(data: const []);
      expect(
        () => cutWav(empty, startSeconds: 0, endSeconds: 1),
        throwsArgumentError,
      );
    });

    test('merges compatible WAV files and rejects mismatched formats', () {
      final firstData = pcm16(100);
      final secondData = pcm16(50);
      final first = buildWav(data: firstData);
      final second = buildWav(data: secondData);
      final merged = mergeWavs([first, second]);
      final info = inspectWav(merged);
      expect(info.frameCount, 150);
      expect(info.durationSeconds, closeTo(0.15, 1e-12));
      expect(merged.sublist(44), [...firstData, ...secondData]);

      final third = buildWav(channels: 2, data: List<int>.filled(40, 0));
      final fourth = buildWav(bits: 24, data: List<int>.filled(30, 0));
      final fifth = buildWav(sampleRate: 2000, data: List<int>.filled(20, 0));
      expect(() => mergeWavs([first]), throwsArgumentError);
      expect(() => mergeWavs([]), throwsArgumentError);
      expect(() => mergeWavs([first, third]), throwsArgumentError);
      expect(() => mergeWavs([first, fourth]), throwsArgumentError);
      expect(() => mergeWavs([first, fifth]), throwsArgumentError);
      expect(
        () => mergeWavs([first, buildWav(data: const [])]),
        throwsArgumentError,
      );

      final oddData = const [1, 2, 3];
      final odd = mergeWavs([
        buildWav(bits: 8, data: oddData),
        buildWav(bits: 8, data: const [4, 5]),
      ]);
      final oddInfo = inspectWav(odd);
      expect(oddInfo.frameCount, 5);
      expect(oddInfo.dataSizeBytes, 5);
    });

    test('splits WAV files into sample-aligned segments', () {
      final data = pcm16(1000);
      final input = buildWav(data: data);
      final parts = splitWav(input, segmentSeconds: 0.3);
      expect(parts, hasLength(4));
      expect(inspectWav(parts[0]).frameCount, 300);
      expect(inspectWav(parts[1]).frameCount, 300);
      expect(inspectWav(parts[2]).frameCount, 300);
      expect(inspectWav(parts[3]).frameCount, 100);
      expect(parts[0].sublist(44), data.sublist(0, 600));
      expect(parts[1].sublist(44), data.sublist(600, 1200));
      expect(parts[2].sublist(44), data.sublist(1200, 1800));
      expect(parts[3].sublist(44), data.sublist(1800, 2000));

      final exact = splitWav(input, segmentSeconds: 0.2);
      expect(exact, hasLength(5));
      for (final part in exact) {
        expect(inspectWav(part).frameCount, 200);
      }
      final single = splitWav(input, segmentSeconds: 99);
      expect(single, hasLength(1));
      expect(inspectWav(single.first).frameCount, 1000);

      final tinyInput = buildWav(data: pcm16(3));
      final tiny = splitWav(tinyInput, segmentSeconds: 0.0001);
      expect(tiny, hasLength(3));
      for (final part in tiny) {
        expect(inspectWav(part).frameCount, 1);
      }

      expect(() => splitWav(input, segmentSeconds: 0), throwsArgumentError);
      expect(() => splitWav(input, segmentSeconds: -1), throwsArgumentError);
      expect(
        () => splitWav(input, segmentSeconds: double.nan),
        throwsArgumentError,
      );
      expect(
        () => splitWav(input, segmentSeconds: double.infinity),
        throwsArgumentError,
      );
      expect(
        () => splitWav(buildWav(data: const []), segmentSeconds: 1),
        throwsArgumentError,
      );
    });

    test('reverses WAV frames while preserving channel layout', () {
      final monoData = pcm16(4);
      final mono = buildWav(data: monoData);
      final reversed = reverseWav(mono);
      final reversedData = reversed.sublist(44);
      final expected = <int>[];
      for (var index = 3; index >= 0; index--) {
        expected.addAll(monoData.sublist(index * 2, (index + 1) * 2));
      }
      expect(reversedData, expected);
      expect(inspectWav(reversed).frameCount, 4);
      expect(inspectWav(reversed).durationSeconds, closeTo(0.004, 1e-12));

      final stereo = buildWav(
        bits: 8,
        channels: 2,
        data: const [1, 2, 3, 4, 5, 6],
      );
      final stereoReversed = reverseWav(stereo);
      expect(stereoReversed.sublist(44), [5, 6, 3, 4, 1, 2]);
      expect(() => reverseWav(buildWav(data: const [])), throwsArgumentError);
    });

    test('normalizes PCM and float WAV peaks', () {
      List<int> s16(int value) => [value & 0xFF, (value >> 8) & 0xFF];

      final mono = buildWav(data: [...s16(1000), ...s16(-2000), ...s16(500)]);
      final half = normalizeWav(mono, targetPeak: 0.5);
      final halfInfo = inspectWav(half);
      expect(halfInfo.frameCount, 3);
      expect(halfInfo.bitsPerSample, 16);
      final halfView = ByteData.sublistView(
        Uint8List.fromList(half.sublist(44)),
      );
      expect(halfView.getInt16(0, Endian.little), 8192);
      expect(halfView.getInt16(2, Endian.little), -16384);
      expect(halfView.getInt16(4, Endian.little), 4096);

      final full = normalizeWav(mono);
      final fullView = ByteData.sublistView(
        Uint8List.fromList(full.sublist(44)),
      );
      expect(fullView.getInt16(0, Endian.little), 16384);
      expect(fullView.getInt16(2, Endian.little), -32767);
      expect(fullView.getInt16(4, Endian.little), 8192);

      final stereo = buildWav(
        data: [...s16(1000), ...s16(-4000), ...s16(500), ...s16(250)],
      );
      final stereoNormalized = normalizeWav(stereo, targetPeak: 0.5);
      final stereoView = ByteData.sublistView(
        Uint8List.fromList(stereoNormalized.sublist(44)),
      );
      expect(stereoView.getInt16(0, Endian.little), 4096);
      expect(stereoView.getInt16(2, Endian.little), -16384);
      expect(stereoView.getInt16(4, Endian.little), 2048);
      expect(stereoView.getInt16(6, Endian.little), 1024);

      final wav8 = buildWav(bits: 8, data: const [128, 228, 78]);
      expect(normalizeWav(wav8, targetPeak: 0.5).sublist(44, 47), [
        128,
        192,
        96,
      ]);
      final silence = buildWav(bits: 8, data: const [128, 128, 128]);
      expect(normalizeWav(silence, targetPeak: 0.5), silence);

      final data24 = [0xE8, 0x03, 0x00, 0x30, 0xF8, 0xFF];
      final normalized24 = normalizeWav(
        buildWav(bits: 24, data: data24),
        targetPeak: 0.5,
      );
      expect(normalized24.sublist(44), [0x00, 0x00, 0x20, 0x00, 0x00, 0xC0]);

      final floatData = ByteData(8);
      floatData.setFloat32(0, 0.125, Endian.little);
      floatData.setFloat32(4, -0.25, Endian.little);
      final floatWav = buildWav(
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final normalizedFloat = normalizeWav(floatWav, targetPeak: 0.5);
      final floatView = ByteData.sublistView(
        Uint8List.fromList(normalizedFloat.sublist(44)),
      );
      expect(floatView.getFloat32(0, Endian.little), closeTo(0.25, 1e-7));
      expect(floatView.getFloat32(4, Endian.little), closeTo(-0.5, 1e-7));

      expect(() => normalizeWav(mono, targetPeak: 0), throwsArgumentError);
      expect(() => normalizeWav(mono, targetPeak: -1), throwsArgumentError);
      expect(() => normalizeWav(mono, targetPeak: 1.5), throwsArgumentError);
      expect(
        () => normalizeWav(mono, targetPeak: double.nan),
        throwsArgumentError,
      );
      expect(() => normalizeWav(buildWav(data: const [])), throwsArgumentError);
      final pcm64 = buildWav(bits: 64, data: List<int>.filled(8, 0));
      expect(() => normalizeWav(pcm64), throwsArgumentError);
    });

    test('trims leading and trailing silence from WAV files', () {
      List<int> s16(int value) => [value & 0xFF, (value >> 8) & 0xFF];

      final data = [
        ...s16(0),
        ...s16(0),
        ...s16(1000),
        ...s16(-2000),
        ...s16(0),
        ...s16(0),
      ];
      final trimmed = trimWavSilence(buildWav(data: data), thresholdDb: -50);
      final info = inspectWav(trimmed);
      expect(info.frameCount, 2);
      expect(info.durationSeconds, closeTo(0.002, 1e-12));
      expect(trimmed.sublist(44), [...s16(1000), ...s16(-2000)]);

      final noSilenceData = [...s16(200), ...s16(-200)];
      final noSilence = buildWav(data: noSilenceData);
      expect(trimWavSilence(noSilence, thresholdDb: -50), noSilence);
      expect(
        () => trimWavSilence(noSilence, thresholdDb: -10),
        throwsArgumentError,
      );
      expect(
        () => trimWavSilence(
          buildWav(data: [...s16(0), ...s16(0)]),
          thresholdDb: -50,
        ),
        throwsArgumentError,
      );

      final floatData = ByteData(20);
      floatData.setFloat32(0, 0.0, Endian.little);
      floatData.setFloat32(4, 0.0, Endian.little);
      floatData.setFloat32(8, 0.25, Endian.little);
      floatData.setFloat32(12, -0.25, Endian.little);
      floatData.setFloat32(16, 0.0, Endian.little);
      final floatWav = buildWav(
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatTrimmed = trimWavSilence(floatWav, thresholdDb: -40);
      expect(inspectWav(floatTrimmed).frameCount, 2);
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatTrimmed.sublist(44)),
      );
      expect(floatView.getFloat32(0, Endian.little), closeTo(0.25, 1e-6));
      expect(floatView.getFloat32(4, Endian.little), closeTo(-0.25, 1e-6));

      expect(
        () => trimWavSilence(buildWav(data: data), thresholdDb: 1),
        throwsArgumentError,
      );
      expect(
        () => trimWavSilence(buildWav(data: data), thresholdDb: -121),
        throwsArgumentError,
      );
      expect(
        () => trimWavSilence(buildWav(data: data), thresholdDb: double.nan),
        throwsArgumentError,
      );
      expect(
        () => trimWavSilence(buildWav(data: const []), thresholdDb: -50),
        throwsArgumentError,
      );
    });

    test('converts WAV mono and stereo channels', () {
      List<int> s16(int value) => [value & 0xFF, (value >> 8) & 0xFF];

      final monoData = [...s16(1000), ...s16(-2000)];
      final mono = buildWav(data: monoData);
      final stereo = convertWavChannels(mono, targetChannels: 2);
      final stereoInfo = inspectWav(stereo);
      expect(stereoInfo.channels, 2);
      expect(stereoInfo.frameCount, 2);
      expect(stereoInfo.blockAlign, 4);
      expect(stereoInfo.byteRate, 4000);
      expect(stereo.sublist(44), [
        ...s16(1000),
        ...s16(1000),
        ...s16(-2000),
        ...s16(-2000),
      ]);

      final backToMono = convertWavChannels(stereo, targetChannels: 1);
      expect(inspectWav(backToMono).channels, 1);
      expect(backToMono.sublist(44), monoData);
      expect(convertWavChannels(mono, targetChannels: 1), mono);

      final mixedData = [...s16(1000), ...s16(-2000), ...s16(500), ...s16(250)];
      final mixed = convertWavChannels(
        buildWav(channels: 2, data: mixedData),
        targetChannels: 1,
      );
      final mixedView = ByteData.sublistView(
        Uint8List.fromList(mixed.sublist(44)),
      );
      expect(mixedView.getInt16(0, Endian.little), -500);
      expect(mixedView.getInt16(2, Endian.little), 375);

      final wav8 = buildWav(
        bits: 8,
        channels: 2,
        data: const [100, 200, 10, 20],
      );
      final mono8 = convertWavChannels(wav8, targetChannels: 1);
      expect(mono8.sublist(44), [150, 16]);

      final floatData = ByteData(8);
      floatData.setFloat32(0, 0.5, Endian.little);
      floatData.setFloat32(4, -0.5, Endian.little);
      final floatWav = buildWav(
        bits: 32,
        formatTag: 3,
        channels: 2,
        data: floatData.buffer.asUint8List(),
      );
      final floatMono = convertWavChannels(floatWav, targetChannels: 1);
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatMono.sublist(44)),
      );
      expect(floatView.getFloat32(0, Endian.little), closeTo(0, 1e-7));

      final threeChannels = buildWav(
        channels: 3,
        bits: 8,
        data: const [1, 2, 3],
      );
      expect(
        () => convertWavChannels(threeChannels, targetChannels: 2),
        throwsArgumentError,
      );
      expect(
        () => convertWavChannels(mono, targetChannels: 0),
        throwsArgumentError,
      );
      expect(
        () => convertWavChannels(mono, targetChannels: 3),
        throwsArgumentError,
      );
      expect(
        () => convertWavChannels(buildWav(data: const []), targetChannels: 2),
        throwsArgumentError,
      );
      final pcm64 = buildWav(bits: 64, data: List<int>.filled(8, 0));
      expect(
        () => convertWavChannels(pcm64, targetChannels: 2),
        throwsArgumentError,
      );
    });

    test('applies linear WAV fade in and fade out', () {
      List<int> s16(int value) => [value & 0xFF, (value >> 8) & 0xFF];
      final data = [...s16(1000), ...s16(1000), ...s16(1000), ...s16(1000)];
      final input = buildWav(data: data);

      final faded = fadeWav(input, fadeInSeconds: 0.002, fadeOutSeconds: 0.002);
      expect(inspectWav(faded).frameCount, 4);
      final fadedView = ByteData.sublistView(
        Uint8List.fromList(faded.sublist(44)),
      );
      expect(fadedView.getInt16(0, Endian.little), 0);
      expect(fadedView.getInt16(2, Endian.little), 500);
      expect(fadedView.getInt16(4, Endian.little), 500);
      expect(fadedView.getInt16(6, Endian.little), 0);

      final fadeInOnly = fadeWav(input, fadeInSeconds: 0.002);
      final fadeInView = ByteData.sublistView(
        Uint8List.fromList(fadeInOnly.sublist(44)),
      );
      expect(fadeInView.getInt16(0, Endian.little), 0);
      expect(fadeInView.getInt16(2, Endian.little), 500);
      expect(fadeInView.getInt16(4, Endian.little), 1000);
      expect(fadeInView.getInt16(6, Endian.little), 1000);

      final fadeOutOnly = fadeWav(input, fadeOutSeconds: 0.002);
      final fadeOutView = ByteData.sublistView(
        Uint8List.fromList(fadeOutOnly.sublist(44)),
      );
      expect(fadeOutView.getInt16(0, Endian.little), 1000);
      expect(fadeOutView.getInt16(2, Endian.little), 1000);
      expect(fadeOutView.getInt16(4, Endian.little), 500);
      expect(fadeOutView.getInt16(6, Endian.little), 0);

      expect(fadeWav(input), input);
      final wav8 = buildWav(bits: 8, data: const [200, 220]);
      expect(fadeWav(wav8, fadeOutSeconds: 0.001).sublist(44), [200, 128]);

      expect(() => fadeWav(input, fadeInSeconds: -1), throwsArgumentError);
      expect(
        () => fadeWav(input, fadeOutSeconds: double.nan),
        throwsArgumentError,
      );
      expect(
        () => fadeWav(input, fadeInSeconds: double.infinity),
        throwsArgumentError,
      );
      expect(
        () => fadeWav(buildWav(data: const []), fadeInSeconds: 1),
        throwsArgumentError,
      );
      final pcm64 = buildWav(bits: 64, data: List<int>.filled(8, 0));
      expect(() => fadeWav(pcm64, fadeInSeconds: 1), throwsArgumentError);
    });

    test('converts WAV bit depth and float sample formats', () {
      List<int> s16(int value) => [value & 0xFF, (value >> 8) & 0xFF];
      final sourceData = [...s16(1000), ...s16(-2000), ...s16(16000)];
      final input = buildWav(data: sourceData);

      final to8 = convertWavBitDepth(input, audioFormat: 1, bitsPerSample: 8);
      final info8 = inspectWav(to8);
      expect(info8.formatLabel, '8-bit PCM');
      expect(info8.frameCount, 3);
      expect(info8.blockAlign, 1);
      expect(info8.dataSizeBytes, 3);
      expect(to8.sublist(44, 47), [132, 120, 190]);

      final to24 = convertWavBitDepth(input, audioFormat: 1, bitsPerSample: 24);
      final info24 = inspectWav(to24);
      expect(info24.formatLabel, '24-bit PCM');
      expect(info24.blockAlign, 3);
      expect(info24.dataSizeBytes, 9);
      expect(to24.sublist(44, 50), [0x00, 0xE8, 0x03, 0x00, 0x30, 0xF8]);
      final roundTrip24 = convertWavBitDepth(
        to24,
        audioFormat: 1,
        bitsPerSample: 16,
      );
      expect(roundTrip24.sublist(44), sourceData);

      final toFloat = convertWavBitDepth(
        input,
        audioFormat: 3,
        bitsPerSample: 32,
      );
      final floatInfo = inspectWav(toFloat);
      expect(floatInfo.formatName, 'IEEE Float');
      expect(floatInfo.formatLabel, '32-bit IEEE Float');
      expect(floatInfo.blockAlign, 4);
      expect(floatInfo.dataSizeBytes, 12);
      final floatView = ByteData.sublistView(
        Uint8List.fromList(toFloat.sublist(44)),
      );
      expect(
        floatView.getFloat32(0, Endian.little),
        closeTo(1000 / 32768, 1e-6),
      );
      expect(
        floatView.getFloat32(4, Endian.little),
        closeTo(-2000 / 32768, 1e-6),
      );
      expect(
        floatView.getFloat32(8, Endian.little),
        closeTo(16000 / 32768, 1e-6),
      );
      final roundTripFloat = convertWavBitDepth(
        toFloat,
        audioFormat: 1,
        bitsPerSample: 16,
      );
      expect(roundTripFloat.sublist(44), sourceData);

      final toFloat64 = convertWavBitDepth(
        toFloat,
        audioFormat: 3,
        bitsPerSample: 64,
      );
      final doubleInfo = inspectWav(toFloat64);
      expect(doubleInfo.formatLabel, '64-bit IEEE Float');
      expect(doubleInfo.blockAlign, 8);
      expect(doubleInfo.dataSizeBytes, 24);
      final doubleView = ByteData.sublistView(
        Uint8List.fromList(toFloat64.sublist(44)),
      );
      expect(
        doubleView.getFloat64(0, Endian.little),
        closeTo(1000 / 32768, 1e-9),
      );

      expect(
        convertWavBitDepth(input, audioFormat: 1, bitsPerSample: 16),
        input,
      );
      expect(
        () => convertWavBitDepth(input, audioFormat: 1, bitsPerSample: 12),
        throwsArgumentError,
      );
      expect(
        () => convertWavBitDepth(input, audioFormat: 3, bitsPerSample: 16),
        throwsArgumentError,
      );
      expect(
        () => convertWavBitDepth(
          buildWav(data: const []),
          audioFormat: 1,
          bitsPerSample: 16,
        ),
        throwsArgumentError,
      );
      final pcm64 = buildWav(bits: 64, data: List<int>.filled(8, 0));
      expect(
        () => convertWavBitDepth(pcm64, audioFormat: 1, bitsPerSample: 16),
        throwsArgumentError,
      );
    });

    test('resamples WAV files with linear interpolation', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final source = buildWav(
        sampleRate: 8000,
        data: encode16(const [0, 16384]),
      );
      final sourceInfo = inspectWav(source);
      expect(sourceInfo.sampleRate, 8000);
      expect(sourceInfo.frameCount, 2);
      expect(resampleWav(source, targetSampleRate: 8000), source);

      final up = resampleWav(source, targetSampleRate: 16000);
      final upInfo = inspectWav(up);
      expect(upInfo.sampleRate, 16000);
      expect(upInfo.frameCount, 4);
      expect(upInfo.bitsPerSample, 16);
      expect(upInfo.byteRate, 32000);
      expect(
        upInfo.durationSeconds,
        closeTo(sourceInfo.durationSeconds, 1e-12),
      );
      expect(decode16(up), [0, 8192, 16384, 16384]);

      final downSource = buildWav(
        sampleRate: 16000,
        data: encode16(const [0, 8192, 16384, 8192]),
      );
      final down = resampleWav(downSource, targetSampleRate: 8000);
      final downInfo = inspectWav(down);
      expect(downInfo.sampleRate, 8000);
      expect(downInfo.frameCount, 2);
      expect(
        downInfo.durationSeconds,
        closeTo(inspectWav(downSource).durationSeconds, 1e-12),
      );
      expect(decode16(down), [0, 16384]);

      final stereoSource = buildWav(
        sampleRate: 8000,
        channels: 2,
        data: encode16(const [1000, -1000, 3000, -3000]),
      );
      final stereoUp = resampleWav(stereoSource, targetSampleRate: 16000);
      final stereoInfo = inspectWav(stereoUp);
      expect(stereoInfo.channels, 2);
      expect(stereoInfo.blockAlign, 4);
      expect(stereoInfo.frameCount, 4);
      expect(stereoInfo.dataSizeBytes, 16);
      expect(decode16(stereoUp), [
        1000,
        -1000,
        2000,
        -2000,
        3000,
        -3000,
        3000,
        -3000,
      ]);

      final floatBytes = ByteData(8)
        ..setFloat32(0, 0.0, Endian.little)
        ..setFloat32(4, 1.0, Endian.little);
      final floatSource = buildWav(
        sampleRate: 8000,
        bits: 32,
        formatTag: 3,
        data: floatBytes.buffer.asUint8List(),
      );
      final floatUp = resampleWav(floatSource, targetSampleRate: 16000);
      final floatInfo = inspectWav(floatUp);
      expect(floatInfo.formatName, 'IEEE Float');
      expect(floatInfo.frameCount, 4);
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatUp.sublist(44)),
      );
      expect(floatView.getFloat32(4, Endian.little), closeTo(0.5, 1e-6));
      expect(floatView.getFloat32(8, Endian.little), 1.0);

      expect(
        () => resampleWav(source, targetSampleRate: 0),
        throwsArgumentError,
      );
      expect(
        () => resampleWav(source, targetSampleRate: -8000),
        throwsArgumentError,
      );
      expect(
        () => resampleWav(source, targetSampleRate: 2000000),
        throwsArgumentError,
      );
      expect(
        () => resampleWav(buildWav(data: const []), targetSampleRate: 44100),
        throwsArgumentError,
      );
      expect(
        () => resampleWav(
          buildWav(sampleRate: 8000, data: encode16(const [0])),
          targetSampleRate: 100,
        ),
        throwsArgumentError,
      );
      expect(
        () => resampleWav(
          buildWav(bits: 64, data: List<int>.filled(8, 0)),
          targetSampleRate: 16000,
        ),
        throwsArgumentError,
      );
    });

    test('mixes compatible WAV files with gains, padding, and normalize', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final a = buildWav(sampleRate: 8000, data: encode16(const [1000, 2000]));
      final b = buildWav(sampleRate: 8000, data: encode16(const [500, -1000]));
      final mixed = mixWavs(a, b);
      final mixedInfo = inspectWav(mixed);
      expect(mixedInfo.sampleRate, 8000);
      expect(mixedInfo.channels, 1);
      expect(mixedInfo.bitsPerSample, 16);
      expect(mixedInfo.frameCount, 2);
      expect(decode16(mixed), [1500, 1000]);

      final bLong = buildWav(
        sampleRate: 8000,
        data: encode16(const [500, -1000, 3000]),
      );
      final padded = mixWavs(a, bLong);
      expect(inspectWav(padded).frameCount, 3);
      expect(decode16(padded), [1500, 1000, 3000]);

      final gained = mixWavs(a, b, firstGain: 2.0, secondGain: 0.5);
      expect(decode16(gained), [2250, 3500]);

      final loudA = buildWav(
        sampleRate: 8000,
        data: encode16(const [16000, -8000]),
      );
      final loudB = buildWav(
        sampleRate: 8000,
        data: encode16(const [8000, -4000]),
      );
      expect(decode16(mixWavs(loudA, loudB)), [23999, -12000]);
      expect(decode16(mixWavs(loudA, loudB, normalize: true)), [32767, -16384]);

      final clippedA = buildWav(
        sampleRate: 8000,
        data: encode16(const [30000]),
      );
      final clippedB = buildWav(
        sampleRate: 8000,
        data: encode16(const [30000]),
      );
      expect(decode16(mixWavs(clippedA, clippedB)), [32767]);

      final stereoA = buildWav(
        sampleRate: 8000,
        channels: 2,
        data: encode16(const [1000, -1000, 2000, -2000]),
      );
      final stereoB = buildWav(
        sampleRate: 8000,
        channels: 2,
        data: encode16(const [500, 1500, -1000, 500]),
      );
      final stereoMix = mixWavs(stereoA, stereoB);
      final stereoInfo = inspectWav(stereoMix);
      expect(stereoInfo.channels, 2);
      expect(stereoInfo.frameCount, 2);
      expect(decode16(stereoMix), [1500, 500, 1000, -1500]);

      final floatA = ByteData(4)..setFloat32(0, 0.25, Endian.little);
      final floatB = ByteData(4)..setFloat32(0, 0.5, Endian.little);
      final floatMix = mixWavs(
        buildWav(
          sampleRate: 8000,
          bits: 32,
          formatTag: 3,
          data: floatA.buffer.asUint8List(),
        ),
        buildWav(
          sampleRate: 8000,
          bits: 32,
          formatTag: 3,
          data: floatB.buffer.asUint8List(),
        ),
      );
      expect(inspectWav(floatMix).formatName, 'IEEE Float');
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatMix.sublist(44)),
      );
      expect(floatView.getFloat32(0, Endian.little), closeTo(0.75, 1e-6));

      expect(
        () => mixWavs(
          a,
          buildWav(sampleRate: 16000, data: encode16(const [1, 2])),
        ),
        throwsArgumentError,
      );
      expect(
        () => mixWavs(
          a,
          buildWav(channels: 2, data: encode16(const [1, 2, 3, 4])),
        ),
        throwsArgumentError,
      );
      expect(
        () => mixWavs(a, buildWav(bits: 8, data: const [1, 2])),
        throwsArgumentError,
      );
      expect(() => mixWavs(a, b, firstGain: -1), throwsArgumentError);
      expect(() => mixWavs(a, b, secondGain: 11), throwsArgumentError);
      expect(() => mixWavs(a, b, firstGain: double.nan), throwsArgumentError);
      expect(
        () => mixWavs(buildWav(sampleRate: 8000, data: const []), b),
        throwsArgumentError,
      );
      expect(
        () => mixWavs(
          buildWav(bits: 64, data: List<int>.filled(8, 0)),
          buildWav(bits: 64, data: List<int>.filled(8, 0)),
        ),
        throwsArgumentError,
      );
    });

    test('applies decibel gain to PCM and float WAV files', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final doubleDb = 20 * math.log(2) / math.log(10);
      expect(gainFromDecibels(0), 1);
      expect(gainFromDecibels(doubleDb), closeTo(2.0, 1e-9));
      expect(gainFromDecibels(-doubleDb), closeTo(0.5, 1e-9));

      final source = buildWav(
        sampleRate: 8000,
        data: encode16(const [1000, -2000, 16000, -16000]),
      );
      expect(amplifyWav(source, gainDb: 0), source);

      final doubled = decode16(amplifyWav(source, gainDb: doubleDb));
      expect(doubled[0], closeTo(2000, 2));
      expect(doubled[1], closeTo(-4000, 2));
      expect(doubled[2], closeTo(32000, 2));
      expect(doubled[3], closeTo(-32000, 2));

      final halved = decode16(amplifyWav(source, gainDb: -doubleDb));
      expect(halved[0], closeTo(500, 2));
      expect(halved[1], closeTo(-1000, 2));
      expect(halved[2], closeTo(8000, 2));
      expect(halved[3], closeTo(-8000, 2));

      final loud = buildWav(
        sampleRate: 8000,
        data: encode16(const [30000, -30000]),
      );
      expect(decode16(amplifyWav(loud, gainDb: doubleDb)), [32767, -32767]);

      final stereo = buildWav(
        sampleRate: 8000,
        channels: 2,
        data: encode16(const [1000, -1000, 2000, -2000]),
      );
      final stereoOut = amplifyWav(stereo, gainDb: doubleDb);
      final stereoInfo = inspectWav(stereoOut);
      expect(stereoInfo.channels, 2);
      expect(stereoInfo.frameCount, 2);
      final stereoValues = decode16(stereoOut);
      expect(stereoValues[0], closeTo(2000, 2));
      expect(stereoValues[1], closeTo(-2000, 2));
      expect(stereoValues[2], closeTo(4000, 2));
      expect(stereoValues[3], closeTo(-4000, 2));

      final floatBytes = ByteData(8)
        ..setFloat32(0, 0.25, Endian.little)
        ..setFloat32(4, -0.5, Endian.little);
      final floatWav = buildWav(
        sampleRate: 8000,
        bits: 32,
        formatTag: 3,
        data: floatBytes.buffer.asUint8List(),
      );
      final floatOut = amplifyWav(floatWav, gainDb: doubleDb);
      expect(inspectWav(floatOut).formatName, 'IEEE Float');
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatOut.sublist(44)),
      );
      expect(floatView.getFloat32(0, Endian.little), closeTo(0.5, 1e-5));
      expect(floatView.getFloat32(4, Endian.little), closeTo(-1.0, 1e-5));

      expect(() => amplifyWav(source, gainDb: -61), throwsArgumentError);
      expect(() => amplifyWav(source, gainDb: 25), throwsArgumentError);
      expect(() => amplifyWav(source, gainDb: double.nan), throwsArgumentError);
      expect(
        () => amplifyWav(buildWav(data: const []), gainDb: 3),
        throwsArgumentError,
      );
      expect(
        () => amplifyWav(
          buildWav(bits: 64, data: List<int>.filled(8, 0)),
          gainDb: 3,
        ),
        throwsArgumentError,
      );
      expect(
        () => amplifyWav(Uint8List.fromList([1, 2, 3]), gainDb: 3),
        throwsFormatException,
      );
      expect(() => gainFromDecibels(-61), throwsArgumentError);
      expect(() => gainFromDecibels(25), throwsArgumentError);
      expect(() => gainFromDecibels(double.nan), throwsArgumentError);
    });

    test('generates sine, square, triangle, and sawtooth WAV tones', () {
      final sine = generateToneWav(
        frequency: 440,
        durationSeconds: 1.0,
        sampleRate: 8000,
        channels: 1,
        bitsPerSample: 16,
        waveform: WavToneWaveform.sine,
        amplitude: 0.5,
      );
      final sineInfo = inspectWav(sine);
      expect(sineInfo.sampleRate, 8000);
      expect(sineInfo.channels, 1);
      expect(sineInfo.bitsPerSample, 16);
      expect(sineInfo.frameCount, 8000);
      expect(sineInfo.durationSeconds, closeTo(1.0, 1e-12));
      expect(sineInfo.formatName, 'PCM');
      expect(sineInfo.formatLabel, '16-bit PCM');
      expect(sineInfo.dataSizeBytes, 16000);
      expect(sineInfo.byteRate, 16000);
      final sineView = ByteData.sublistView(
        Uint8List.fromList(sine.sublist(44)),
      );
      expect(sineView.getInt16(0, Endian.little), 0);
      final expected100 =
          (0.5 * math.sin(2 * math.pi * 440 * 100 / 8000) * 32767).round();
      expect(
        sineView.getInt16(100 * 2, Endian.little),
        closeTo(expected100, 1),
      );

      final square = generateToneWav(
        frequency: 200,
        durationSeconds: 1.0,
        sampleRate: 8000,
        waveform: WavToneWaveform.square,
        amplitude: 0.5,
      );
      final squareView = ByteData.sublistView(
        Uint8List.fromList(square.sublist(44)),
      );
      expect(squareView.getInt16(1 * 2, Endian.little), 16384);
      expect(squareView.getInt16(30 * 2, Endian.little), -16384);

      final triangle = generateToneWav(
        frequency: 1000,
        durationSeconds: 0.001,
        sampleRate: 8000,
        waveform: WavToneWaveform.triangle,
        amplitude: 1.0,
      );
      expect(inspectWav(triangle).frameCount, 8);
      final triangleView = ByteData.sublistView(
        Uint8List.fromList(triangle.sublist(44)),
      );
      expect(triangleView.getInt16(0, Endian.little), 0);
      expect(triangleView.getInt16(2 * 2, Endian.little), 32767);
      expect(triangleView.getInt16(6 * 2, Endian.little), -32767);

      final sawtooth = generateToneWav(
        frequency: 1000,
        durationSeconds: 0.001,
        sampleRate: 8000,
        waveform: WavToneWaveform.sawtooth,
        amplitude: 1.0,
      );
      final sawtoothView = ByteData.sublistView(
        Uint8List.fromList(sawtooth.sublist(44)),
      );
      expect(sawtoothView.getInt16(0, Endian.little), -32767);
      expect(sawtoothView.getInt16(4 * 2, Endian.little), 0);

      final stereo = generateToneWav(
        frequency: 500,
        durationSeconds: 0.002,
        sampleRate: 8000,
        channels: 2,
        waveform: WavToneWaveform.sine,
        amplitude: 0.5,
      );
      final stereoInfo = inspectWav(stereo);
      expect(stereoInfo.channels, 2);
      expect(stereoInfo.blockAlign, 4);
      expect(stereoInfo.frameCount, 16);
      expect(stereoInfo.dataSizeBytes, 64);
      final stereoView = ByteData.sublistView(
        Uint8List.fromList(stereo.sublist(44)),
      );
      expect(
        stereoView.getInt16(2 * 4, Endian.little),
        stereoView.getInt16(2 * 4 + 2, Endian.little),
      );

      final eightBit = generateToneWav(
        frequency: 250,
        durationSeconds: 0.002,
        sampleRate: 1000,
        bitsPerSample: 8,
        waveform: WavToneWaveform.sine,
        amplitude: 0.5,
      );
      final eightInfo = inspectWav(eightBit);
      expect(eightInfo.bitsPerSample, 8);
      expect(eightInfo.frameCount, 2);
      expect(eightInfo.formatLabel, '8-bit PCM');
      expect(eightBit.sublist(44, 46), [128, 192]);

      expect(WavToneWaveform.sine.label, 'Sine');
      expect(WavToneWaveform.square.label, 'Square');
      expect(WavToneWaveform.triangle.label, 'Triangle');
      expect(WavToneWaveform.sawtooth.label, 'Sawtooth');

      expect(() => generateToneWav(frequency: 0), throwsArgumentError);
      expect(() => generateToneWav(frequency: -10), throwsArgumentError);
      expect(
        () => generateToneWav(frequency: 500, sampleRate: 800),
        throwsArgumentError,
      );
      expect(() => generateToneWav(durationSeconds: 0), throwsArgumentError);
      expect(() => generateToneWav(durationSeconds: -1), throwsArgumentError);
      expect(() => generateToneWav(durationSeconds: 301), throwsArgumentError);
      expect(
        () => generateToneWav(durationSeconds: double.nan),
        throwsArgumentError,
      );
      expect(() => generateToneWav(sampleRate: 0), throwsArgumentError);
      expect(() => generateToneWav(sampleRate: 2000000), throwsArgumentError);
      expect(() => generateToneWav(channels: 3), throwsArgumentError);
      expect(() => generateToneWav(bitsPerSample: 12), throwsArgumentError);
      expect(() => generateToneWav(bitsPerSample: 64), throwsArgumentError);
      expect(() => generateToneWav(amplitude: -0.1), throwsArgumentError);
      expect(() => generateToneWav(amplitude: 1.1), throwsArgumentError);
      expect(
        () => generateToneWav(durationSeconds: 0.0001, sampleRate: 1000),
        throwsArgumentError,
      );
      expect(() => generateToneWav(frequency: double.nan), throwsArgumentError);
      expect(() => generateToneWav(amplitude: double.nan), throwsArgumentError);
    });

    test('loops WAV frames and preserves format and header details', () {
      final data = [for (var index = 0; index < 8; index++) index];
      final source = buildWav(sampleRate: 8000, data: data);
      final info = inspectWav(source);
      expect(info.frameCount, 4);
      final looped = loopWav(source, repetitions: 3);
      final loopInfo = inspectWav(looped);
      expect(loopInfo.sampleRate, 8000);
      expect(loopInfo.bitsPerSample, 16);
      expect(loopInfo.channels, 1);
      expect(loopInfo.frameCount, 12);
      expect(
        loopInfo.durationSeconds,
        closeTo(info.durationSeconds * 3, 1e-12),
      );
      expect(looped.sublist(44), [...data, ...data, ...data]);
      expect(loopWav(source, repetitions: 1), source);

      final stereoData = List<int>.generate(30, (index) => index);
      final stereo = buildWav(channels: 2, bits: 24, data: stereoData);
      final stereoLoop = loopWav(stereo, repetitions: 2);
      final stereoInfo = inspectWav(stereoLoop);
      expect(stereoInfo.channels, 2);
      expect(stereoInfo.bitsPerSample, 24);
      expect(stereoInfo.blockAlign, 6);
      expect(stereoInfo.frameCount, 10);
      expect(stereoInfo.dataSizeBytes, 60);
      expect(stereoLoop.sublist(44), [...stereoData, ...stereoData]);

      final odd = buildWav(bits: 8, data: const [1, 2, 3]);
      final oddLoop = loopWav(odd, repetitions: 2);
      final oddInfo = inspectWav(oddLoop);
      expect(oddInfo.frameCount, 6);
      expect(oddInfo.dataSizeBytes, 6);
      expect(oddLoop.sublist(44, 50), [1, 2, 3, 1, 2, 3]);

      expect(() => loopWav(source, repetitions: 0), throwsArgumentError);
      expect(() => loopWav(source, repetitions: 101), throwsArgumentError);
      expect(
        () => loopWav(buildWav(data: const []), repetitions: 2),
        throwsArgumentError,
      );
      expect(
        () => loopWav(Uint8List.fromList([1, 2, 3]), repetitions: 2),
        throwsFormatException,
      );
    });

    test('formats WAV info reports with core header fields', () {
      final info = inspectWav(buildWav(sampleRate: 8000, data: pcm16(2)));
      final report = formatWavInfoReport(info, fileName: 'test.wav');
      expect(report, contains('File: test.wav'));
      expect(report, contains('Format: 16-bit PCM'));
      expect(report, contains('Encoding: PCM'));
      expect(report, contains('Channels: Mono'));
      expect(report, contains('Sample rate: 8000 Hz'));
      expect(report, contains('Bit depth: 16-bit'));
      expect(report, contains('Frames: 2'));
      expect(report, contains('Block align: 2 bytes'));
      expect(report, contains('Data size: 4 B (4 bytes)'));
      expect(formatWavInfoReport(info), isNot(contains('File:')));
    });

    test('rejects invalid WAV files', () {
      expect(() => inspectWav(Uint8List(0)), throwsFormatException);
      expect(
        () => inspectWav(Uint8List.fromList(ascii.encode('not a wav file'))),
        throwsFormatException,
      );
      final headerOnly = Uint8List.fromList([
        ...ascii.encode('RIFF'),
        0,
        0,
        0,
        0,
        ...ascii.encode('WAVE'),
      ]);
      expect(() => inspectWav(headerOnly), throwsFormatException);
      final valid = buildWav(data: pcm16(10));
      expect(
        () => inspectWav(Uint8List.sublistView(valid, 0, valid.length - 4)),
        throwsFormatException,
      );
      final isAdpcm = buildWav(formatTag: 2, data: const [1, 2, 3, 4]);
      expect(() => inspectWav(isAdpcm), throwsFormatException);
    });

    test('measures and removes per-channel WAV DC offset', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];

      final mono8 = buildWav(bits: 8, data: const [160, 160, 160]);
      expect(measureWavDcOffsets(mono8).single, closeTo(0.25, 1e-12));
      final fixed8 = removeWavDcOffset(mono8);
      expect(inspectWav(fixed8).frameCount, 3);
      expect(fixed8.sublist(44, 47), [128, 128, 128]);

      final mono16 = buildWav(data: encode16(const [1000, 2000, 3000, 4000]));
      expect(measureWavDcOffsets(mono16).single, closeTo(2500 / 32768, 1e-9));
      final fixed16 = removeWavDcOffset(mono16);
      final view16 = ByteData.sublistView(
        Uint8List.fromList(fixed16.sublist(44)),
      );
      final samples16 = [
        for (var offset = 0; offset < view16.lengthInBytes; offset += 2)
          view16.getInt16(offset, Endian.little),
      ];
      expect(samples16, [-1500, -500, 500, 1500]);

      final stereo = buildWav(
        channels: 2,
        data: encode16(const [1000, -2000, 3000, -1000]),
      );
      final stereoOffsets = measureWavDcOffsets(stereo);
      expect(stereoOffsets[0], closeTo(2000 / 32768, 1e-9));
      expect(stereoOffsets[1], closeTo(-1500 / 32768, 1e-9));
      final fixedStereo = removeWavDcOffset(stereo);
      final stereoView = ByteData.sublistView(
        Uint8List.fromList(fixedStereo.sublist(44)),
      );
      expect(
        [
          for (var offset = 0; offset < stereoView.lengthInBytes; offset += 2)
            stereoView.getInt16(offset, Endian.little),
        ],
        [-1000, -500, 1000, 500],
      );

      final floatData = ByteData(16);
      floatData.setFloat32(0, 0.2, Endian.little);
      floatData.setFloat32(4, 0.4, Endian.little);
      floatData.setFloat32(8, -0.2, Endian.little);
      floatData.setFloat32(12, 0.0, Endian.little);
      final floatWav = buildWav(
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      expect(measureWavDcOffsets(floatWav).single, closeTo(0.1, 1e-6));
      final fixedFloat = removeWavDcOffset(floatWav);
      final floatView = ByteData.sublistView(
        Uint8List.fromList(fixedFloat.sublist(44)),
      );
      expect(floatView.getFloat32(0, Endian.little), closeTo(0.1, 1e-6));
      expect(floatView.getFloat32(4, Endian.little), closeTo(0.3, 1e-6));
      expect(floatView.getFloat32(8, Endian.little), closeTo(-0.3, 1e-6));
      expect(floatView.getFloat32(12, Endian.little), closeTo(-0.1, 1e-6));

      final zeroData = ByteData(16);
      zeroData.setFloat32(0, 0.0, Endian.little);
      zeroData.setFloat32(4, -0.5, Endian.little);
      zeroData.setFloat32(8, 0.5, Endian.little);
      zeroData.setFloat32(12, 0.0, Endian.little);
      final zeroWav = buildWav(
        bits: 32,
        formatTag: 3,
        data: zeroData.buffer.asUint8List(),
      );
      expect(removeWavDcOffset(zeroWav), zeroWav);
    });

    test('rejects invalid and unsupported WAV files for DC removal', () {
      final empty = buildWav(data: const []);
      expect(() => measureWavDcOffsets(empty), throwsArgumentError);
      expect(() => removeWavDcOffset(empty), throwsArgumentError);
      final adpcm = buildWav(formatTag: 2, data: const [1, 2, 3, 4]);
      expect(() => measureWavDcOffsets(adpcm), throwsFormatException);
      final pcm64 = buildWav(bits: 64, data: List<int>.filled(8, 0));
      expect(() => removeWavDcOffset(pcm64), throwsArgumentError);
      expect(
        () => measureWavDcOffsets(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });

    test('renders styled WAV waveform PNG images', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];

      final tone = buildWav(
        data: encode16(const [16384, -16384, 16384, -16384]),
      );
      final png = generateWavWaveformPng(
        tone,
        width: 20,
        height: 20,
        style: WavWaveformStyle.monochrome,
      );
      final decoded = img.decodeImage(png);
      expect(decoded, isNotNull);
      expect(decoded!.width, 20);
      expect(decoded.height, 20);
      final corner = decoded.getPixel(0, 0);
      expect([corner.r, corner.g, corner.b], [255, 255, 255]);
      var wavePixels = 0;
      for (var y = 0; y < decoded.height; y++) {
        for (var x = 0; x < decoded.width; x++) {
          final pixel = decoded.getPixel(x, y);
          if (pixel.r == 17 && pixel.g == 24 && pixel.b == 39) wavePixels++;
        }
      }
      expect(wavePixels, greaterThan(0));

      final silence = buildWav(data: encode16(const [0, 0, 0, 0]));
      final silencePng = generateWavWaveformPng(
        silence,
        width: 20,
        height: 20,
        style: WavWaveformStyle.ocean,
      );
      final silenceDecoded = img.decodeImage(silencePng)!;
      final centerPixel = silenceDecoded.getPixel(0, 10);
      expect([centerPixel.r, centerPixel.g, centerPixel.b], [56, 189, 248]);
      final backgroundPixel = silenceDecoded.getPixel(0, 0);
      expect(
        [backgroundPixel.r, backgroundPixel.g, backgroundPixel.b],
        [15, 23, 42],
      );

      final floatData = ByteData(8);
      floatData.setFloat32(0, -0.8, Endian.little);
      floatData.setFloat32(4, 0.8, Endian.little);
      final floatWav = buildWav(
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      expect(
        img.decodeImage(
          generateWavWaveformPng(floatWav, width: 16, height: 16),
        ),
        isNotNull,
      );
      expect(WavWaveformStyle.values.map((style) => style.label).toList(), [
        'Ocean',
        'Neon',
        'Monochrome',
        'Sunset',
      ]);

      expect(() => generateWavWaveformPng(tone, width: 8), throwsArgumentError);
      expect(
        () => generateWavWaveformPng(tone, width: 5000),
        throwsArgumentError,
      );
      expect(
        () => generateWavWaveformPng(tone, height: 8),
        throwsArgumentError,
      );
      expect(
        () => generateWavWaveformPng(tone, height: 3000),
        throwsArgumentError,
      );
      expect(
        () => generateWavWaveformPng(buildWav(data: const [])),
        throwsArgumentError,
      );
      final adpcm = buildWav(formatTag: 2, data: const [1, 2, 3, 4]);
      expect(() => generateWavWaveformPng(adpcm), throwsFormatException);
      final pcm64 = buildWav(bits: 64, data: List<int>.filled(8, 0));
      expect(() => generateWavWaveformPng(pcm64), throwsArgumentError);
      expect(
        () => generateWavWaveformPng(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });

    test('applies feedback echo to PCM and float WAV files', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final mono = buildWav(
        sampleRate: 1000,
        data: encode16(const [1000, 0, 0, 0, 0, 0, 0, 0]),
      );
      final echoed = applyWavEcho(mono, delayMs: 2, feedback: 0.5, mix: 0.5);
      expect(inspectWav(echoed).frameCount, 8);
      expect(decode16(echoed), [1000, 0, 500, 0, 250, 0, 125, 0]);
      expect(applyWavEcho(mono, delayMs: 2, feedback: 0.5, mix: 0), mono);

      final stereo = buildWav(
        channels: 2,
        sampleRate: 1000,
        data: encode16(const [1000, -2000, 0, 0, 0, 0, 0, 0]),
      );
      final stereoEcho = applyWavEcho(
        stereo,
        delayMs: 1,
        feedback: 0.5,
        mix: 0.5,
      );
      expect(decode16(stereoEcho), [
        1000,
        -2000,
        500,
        -1000,
        250,
        -500,
        125,
        -250,
      ]);

      final floatData = ByteData(12);
      floatData.setFloat32(0, 0.5, Endian.little);
      floatData.setFloat32(4, 0.0, Endian.little);
      floatData.setFloat32(8, 0.0, Endian.little);
      final floatWav = buildWav(
        bits: 32,
        formatTag: 3,
        sampleRate: 1000,
        data: floatData.buffer.asUint8List(),
      );
      final floatEcho = applyWavEcho(floatWav, delayMs: 1, feedback: 0, mix: 1);
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatEcho.sublist(44)),
      );
      expect(floatView.getFloat32(0, Endian.little), closeTo(0.5, 1e-6));
      expect(floatView.getFloat32(4, Endian.little), closeTo(0.5, 1e-6));
      expect(floatView.getFloat32(8, Endian.little), closeTo(0, 1e-6));

      final shortClip = buildWav(
        sampleRate: 1000,
        data: encode16(const [1000, -1000]),
      );
      final longerDelay = applyWavEcho(
        shortClip,
        delayMs: 50,
        feedback: 0.5,
        mix: 0.5,
      );
      expect(decode16(longerDelay), [1000, -1000]);

      final loud = buildWav(
        sampleRate: 1000,
        data: encode16(const [20000, 0, 0, 0]),
      );
      expect(
        inspectWav(
          applyWavEcho(loud, delayMs: 1, feedback: 0.9, mix: 1),
        ).frameCount,
        4,
      );

      expect(() => applyWavEcho(mono, delayMs: 0), throwsArgumentError);
      expect(() => applyWavEcho(mono, delayMs: 5001), throwsArgumentError);
      expect(() => applyWavEcho(mono, feedback: -0.1), throwsArgumentError);
      expect(() => applyWavEcho(mono, feedback: 0.96), throwsArgumentError);
      expect(() => applyWavEcho(mono, mix: -0.1), throwsArgumentError);
      expect(() => applyWavEcho(mono, mix: 1.1), throwsArgumentError);
      expect(() => applyWavEcho(buildWav(data: const [])), throwsArgumentError);
      expect(
        () => applyWavEcho(buildWav(formatTag: 2, data: const [1, 2, 3, 4])),
        throwsFormatException,
      );
      expect(
        () => applyWavEcho(buildWav(bits: 64, data: List<int>.filled(8, 0))),
        throwsArgumentError,
      );
      expect(
        () => applyWavEcho(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });

    test('changes WAV playback speed by linear resampling', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final mono = buildWav(
        sampleRate: 1000,
        data: encode16(const [1000, 2000, 3000, 4000]),
      );
      final faster = changeWavSpeed(mono, speed: 2);
      expect(inspectWav(faster).frameCount, 2);
      expect(decode16(faster), [1000, 3000]);

      final slower = changeWavSpeed(mono, speed: 0.5);
      expect(inspectWav(slower).frameCount, 8);
      expect(decode16(slower), [
        1000,
        1500,
        2000,
        2500,
        3000,
        3500,
        4000,
        4000,
      ]);
      expect(changeWavSpeed(mono, speed: 1), mono);

      final stereo = buildWav(
        channels: 2,
        sampleRate: 1000,
        data: encode16(const [
          1000,
          -1000,
          2000,
          -2000,
          3000,
          -3000,
          4000,
          -4000,
        ]),
      );
      expect(decode16(changeWavSpeed(stereo, speed: 2)), [
        1000,
        -1000,
        3000,
        -3000,
      ]);

      final floatData = ByteData(16);
      floatData.setFloat32(0, 0.2, Endian.little);
      floatData.setFloat32(4, 0.4, Endian.little);
      floatData.setFloat32(8, 0.6, Endian.little);
      floatData.setFloat32(12, 0.8, Endian.little);
      final floatWav = buildWav(
        bits: 32,
        formatTag: 3,
        sampleRate: 1000,
        data: floatData.buffer.asUint8List(),
      );
      final floatFast = changeWavSpeed(floatWav, speed: 2);
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatFast.sublist(44)),
      );
      expect(floatView.lengthInBytes, 8);
      expect(floatView.getFloat32(0, Endian.little), closeTo(0.2, 1e-6));
      expect(floatView.getFloat32(4, Endian.little), closeTo(0.6, 1e-6));

      expect(() => changeWavSpeed(mono, speed: 0.2), throwsArgumentError);
      expect(() => changeWavSpeed(mono, speed: 4.1), throwsArgumentError);
      expect(
        () => changeWavSpeed(mono, speed: double.nan),
        throwsArgumentError,
      );
      expect(
        () => changeWavSpeed(mono, speed: double.infinity),
        throwsArgumentError,
      );
      expect(
        () => changeWavSpeed(buildWav(data: const []), speed: 2),
        throwsArgumentError,
      );
      expect(
        () => changeWavSpeed(
          buildWav(formatTag: 2, data: const [1, 2, 3, 4]),
          speed: 2,
        ),
        throwsFormatException,
      );
      expect(
        () => changeWavSpeed(
          buildWav(bits: 64, data: List<int>.filled(8, 0)),
          speed: 2,
        ),
        throwsArgumentError,
      );
      expect(
        () => changeWavSpeed(Uint8List.fromList([1, 2, 3]), speed: 2),
        throwsFormatException,
      );
    });

    test('applies tremolo modulation to PCM and float WAV files', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final mono = buildWav(
        sampleRate: 4,
        data: encode16(const [10000, 10000, 10000, 10000]),
      );
      final modulated = applyWavTremolo(
        mono,
        rateHz: 1,
        depth: 1,
        waveform: WavTremoloWaveform.sine,
      );
      expect(decode16(modulated), [5000, 0, 5000, 10000]);
      expect(applyWavTremolo(mono, rateHz: 1, depth: 0), mono);
      final square = applyWavTremolo(
        mono,
        rateHz: 1,
        depth: 1,
        waveform: WavTremoloWaveform.square,
      );
      expect(decode16(square), [0, 0, 0, 10000]);

      final stereo = buildWav(
        channels: 2,
        sampleRate: 4,
        data: encode16(const [
          10000,
          -10000,
          10000,
          -10000,
          10000,
          -10000,
          10000,
          -10000,
        ]),
      );
      expect(decode16(applyWavTremolo(stereo, rateHz: 1, depth: 1)), [
        5000,
        -5000,
        0,
        0,
        5000,
        -5000,
        10000,
        -10000,
      ]);

      final floatData = ByteData(16);
      for (var index = 0; index < 4; index++) {
        floatData.setFloat32(index * 4, 0.5, Endian.little);
      }
      final floatWav = buildWav(
        bits: 32,
        formatTag: 3,
        sampleRate: 4,
        data: floatData.buffer.asUint8List(),
      );
      final floatMod = applyWavTremolo(floatWav, rateHz: 1, depth: 1);
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatMod.sublist(44)),
      );
      expect(floatView.getFloat32(0, Endian.little), closeTo(0.25, 1e-6));
      expect(floatView.getFloat32(4, Endian.little), closeTo(0, 1e-6));
      expect(floatView.getFloat32(8, Endian.little), closeTo(0.25, 1e-6));
      expect(floatView.getFloat32(12, Endian.little), closeTo(0.5, 1e-6));
      expect(WavTremoloWaveform.values.map((value) => value.label).toList(), [
        'Sine',
        'Triangle',
        'Square',
      ]);

      expect(() => applyWavTremolo(mono, rateHz: 0), throwsArgumentError);
      expect(() => applyWavTremolo(mono, rateHz: 50.1), throwsArgumentError);
      expect(
        () => applyWavTremolo(mono, rateHz: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavTremolo(mono, depth: -0.1), throwsArgumentError);
      expect(() => applyWavTremolo(mono, depth: 1.1), throwsArgumentError);
      expect(
        () => applyWavTremolo(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavTremolo(buildWav(formatTag: 2, data: const [1, 2, 3, 4])),
        throwsFormatException,
      );
      expect(
        () => applyWavTremolo(buildWav(bits: 64, data: List<int>.filled(8, 0))),
        throwsArgumentError,
      );
      expect(
        () => applyWavTremolo(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });

    test('applies noise gate to PCM and float WAV files', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final mono = buildWav(
        sampleRate: 1000,
        data: encode16(const [8000, 100, 8000, 100, 0, 0]),
      );
      final gated = applyWavNoiseGate(mono, thresholdDb: -40);
      expect(decode16(gated), [8000, 0, 8000, 0, 0, 0]);

      final thresholded = buildWav(
        sampleRate: 1000,
        data: encode16(const [8000, 1000, 100, 6000]),
      );
      expect(decode16(applyWavNoiseGate(thresholded, thresholdDb: -20)), [
        8000,
        0,
        0,
        6000,
      ]);

      final stereo = buildWav(
        channels: 2,
        sampleRate: 1000,
        data: encode16(const [8000, -8000, 100, -100]),
      );
      expect(decode16(applyWavNoiseGate(stereo, thresholdDb: -40)), [
        8000,
        -8000,
        0,
        0,
      ]);

      final floatData = ByteData(16);
      floatData.setFloat32(0, 0.5, Endian.little);
      floatData.setFloat32(4, 0.005, Endian.little);
      floatData.setFloat32(8, 0.005, Endian.little);
      floatData.setFloat32(12, 0.005, Endian.little);
      final floatWav = buildWav(
        bits: 32,
        formatTag: 3,
        sampleRate: 1000,
        data: floatData.buffer.asUint8List(),
      );
      final released = applyWavNoiseGate(
        floatWav,
        thresholdDb: -40,
        releaseMs: 100,
      );
      final releaseView = ByteData.sublistView(
        Uint8List.fromList(released.sublist(44)),
      );
      expect(releaseView.getFloat32(0, Endian.little), closeTo(0.5, 1e-6));
      expect(
        releaseView.getFloat32(4, Endian.little),
        closeTo(0.00495025, 1e-5),
      );
      expect(
        releaseView.getFloat32(8, Endian.little),
        closeTo(0.00490099, 1e-5),
      );
      expect(
        releaseView.getFloat32(12, Endian.little),
        closeTo(0.00485220, 1e-5),
      );

      final attacked = applyWavNoiseGate(
        floatWav,
        thresholdDb: -40,
        attackMs: 100,
      );
      final attackView = ByteData.sublistView(
        Uint8List.fromList(attacked.sublist(44)),
      );
      expect(
        attackView.getFloat32(0, Endian.little),
        closeTo(0.00497508, 1e-5),
      );
      expect(attackView.getFloat32(4, Endian.little), closeTo(0, 1e-6));

      expect(
        () => applyWavNoiseGate(mono, thresholdDb: -121),
        throwsArgumentError,
      );
      expect(
        () => applyWavNoiseGate(mono, thresholdDb: 1),
        throwsArgumentError,
      );
      expect(
        () => applyWavNoiseGate(mono, thresholdDb: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavNoiseGate(mono, attackMs: -1), throwsArgumentError);
      expect(
        () => applyWavNoiseGate(mono, attackMs: 1001),
        throwsArgumentError,
      );
      expect(() => applyWavNoiseGate(mono, releaseMs: -1), throwsArgumentError);
      expect(
        () => applyWavNoiseGate(mono, releaseMs: 5001),
        throwsArgumentError,
      );
      expect(
        () => applyWavNoiseGate(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () =>
            applyWavNoiseGate(buildWav(formatTag: 2, data: const [1, 2, 3, 4])),
        throwsFormatException,
      );
      expect(
        () =>
            applyWavNoiseGate(buildWav(bits: 64, data: List<int>.filled(8, 0))),
        throwsArgumentError,
      );
      expect(
        () => applyWavNoiseGate(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });

    test('compresses PCM and float WAV files above threshold', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      const halfThresholdDb = -6.020599913279624;
      final floatData = ByteData(12);
      floatData.setFloat32(0, 0.2, Endian.little);
      floatData.setFloat32(4, 0.8, Endian.little);
      floatData.setFloat32(8, 0.2, Endian.little);
      final floatWav = buildWav(
        bits: 32,
        formatTag: 3,
        sampleRate: 1000,
        data: floatData.buffer.asUint8List(),
      );
      final compressed = applyWavCompressor(
        floatWav,
        thresholdDb: halfThresholdDb,
        ratio: 2,
        attackMs: 0,
        releaseMs: 0,
      );
      final view = ByteData.sublistView(
        Uint8List.fromList(compressed.sublist(44)),
      );
      expect(view.getFloat32(0, Endian.little), closeTo(0.2, 1e-5));
      expect(view.getFloat32(4, Endian.little), closeTo(0.632455532, 1e-4));
      expect(view.getFloat32(8, Endian.little), closeTo(0.2, 1e-5));

      final makeupData = ByteData(8);
      makeupData.setFloat32(0, 0.1, Endian.little);
      makeupData.setFloat32(4, 0.1, Endian.little);
      final makeupWav = buildWav(
        bits: 32,
        formatTag: 3,
        sampleRate: 1000,
        data: makeupData.buffer.asUint8List(),
      );
      final makeup = applyWavCompressor(
        makeupWav,
        thresholdDb: halfThresholdDb,
        ratio: 2,
        attackMs: 0,
        releaseMs: 0,
        makeupDb: 6.020599913279624,
      );
      final makeupView = ByteData.sublistView(
        Uint8List.fromList(makeup.sublist(44)),
      );
      expect(makeupView.getFloat32(0, Endian.little), closeTo(0.2, 1e-5));
      expect(makeupView.getFloat32(4, Endian.little), closeTo(0.2, 1e-5));

      final stereoData = ByteData(16);
      stereoData.setFloat32(0, 0.8, Endian.little);
      stereoData.setFloat32(4, -0.8, Endian.little);
      stereoData.setFloat32(8, 0.2, Endian.little);
      stereoData.setFloat32(12, -0.2, Endian.little);
      final stereoWav = buildWav(
        bits: 32,
        formatTag: 3,
        channels: 2,
        sampleRate: 1000,
        data: stereoData.buffer.asUint8List(),
      );
      final stereoCompressed = applyWavCompressor(
        stereoWav,
        thresholdDb: halfThresholdDb,
        ratio: 2,
        attackMs: 0,
        releaseMs: 0,
      );
      final stereoView = ByteData.sublistView(
        Uint8List.fromList(stereoCompressed.sublist(44)),
      );
      expect(
        stereoView.getFloat32(0, Endian.little),
        closeTo(0.632455532, 1e-4),
      );
      expect(
        stereoView.getFloat32(4, Endian.little),
        closeTo(-0.632455532, 1e-4),
      );
      expect(stereoView.getFloat32(8, Endian.little), closeTo(0.2, 1e-5));
      expect(stereoView.getFloat32(12, Endian.little), closeTo(-0.2, 1e-5));

      final pcm = buildWav(
        sampleRate: 1000,
        data: encode16(const [6554, 26214]),
      );
      final pcmCompressed = applyWavCompressor(
        pcm,
        thresholdDb: halfThresholdDb,
        ratio: 2,
        attackMs: 0,
        releaseMs: 0,
      );
      final pcmSamples = decode16(pcmCompressed);
      expect(pcmSamples[0], 6554);
      expect(pcmSamples[1], inInclusiveRange(20720, 20724));
      expect(applyWavCompressor(pcm, ratio: 1, makeupDb: 0), pcm);

      expect(
        () => applyWavCompressor(pcm, thresholdDb: -61),
        throwsArgumentError,
      );
      expect(
        () => applyWavCompressor(pcm, thresholdDb: 1),
        throwsArgumentError,
      );
      expect(() => applyWavCompressor(pcm, ratio: 0.5), throwsArgumentError);
      expect(() => applyWavCompressor(pcm, ratio: 21), throwsArgumentError);
      expect(() => applyWavCompressor(pcm, attackMs: -1), throwsArgumentError);
      expect(() => applyWavCompressor(pcm, attackMs: 201), throwsArgumentError);
      expect(() => applyWavCompressor(pcm, releaseMs: -1), throwsArgumentError);
      expect(
        () => applyWavCompressor(pcm, releaseMs: 2001),
        throwsArgumentError,
      );
      expect(() => applyWavCompressor(pcm, makeupDb: -25), throwsArgumentError);
      expect(() => applyWavCompressor(pcm, makeupDb: 25), throwsArgumentError);
      expect(
        () => applyWavCompressor(pcm, thresholdDb: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavCompressor(buildWav(data: const []), ratio: 2),
        throwsArgumentError,
      );
      expect(
        () => applyWavCompressor(
          buildWav(formatTag: 2, data: const [1, 2, 3, 4]),
          ratio: 2,
        ),
        throwsFormatException,
      );
      expect(
        () => applyWavCompressor(
          buildWav(bits: 64, data: List<int>.filled(8, 0)),
          ratio: 2,
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavCompressor(Uint8List.fromList([1, 2, 3]), ratio: 2),
        throwsFormatException,
      );
    });
    test('generates deterministic colored noise WAV files', () {
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(wav, 44);
        return [
          for (var i = 0; i < view.lengthInBytes ~/ 2; i++)
            view.getInt16(i * 2, Endian.little),
        ];
      }

      final white = generateNoiseWav(
        durationSeconds: 0.01,
        sampleRate: 44100,
        seed: 7,
      );
      final info = inspectWav(white);
      expect(info.audioFormat, 1);
      expect(info.channels, 2);
      expect(info.sampleRate, 44100);
      expect(info.bitsPerSample, 16);
      expect(info.frameCount, 441);
      expect(
        generateNoiseWav(durationSeconds: 0.01, sampleRate: 44100, seed: 7),
        white,
      );
      expect(
        generateNoiseWav(durationSeconds: 0.01, sampleRate: 44100, seed: 8),
        isNot(white),
      );

      final samples = decode16(white);
      expect(samples.where((sample) => sample != 0), isNotEmpty);
      expect(samples.every((sample) => sample.abs() <= 16384), isTrue);

      for (final color in WavNoiseColor.values) {
        final bytes = generateNoiseWav(
          durationSeconds: 0.02,
          sampleRate: 8000,
          channels: 1,
          color: color,
          amplitude: 0.8,
          seed: 42,
        );
        final decoded = decode16(bytes);
        expect(decoded.where((sample) => sample != 0), isNotEmpty);
        expect(decoded.every((sample) => sample.abs() <= 26214), isTrue);
      }
      expect(
        generateNoiseWav(
          durationSeconds: 0.02,
          sampleRate: 8000,
          channels: 1,
          color: WavNoiseColor.white,
          seed: 3,
        ),
        isNot(
          generateNoiseWav(
            durationSeconds: 0.02,
            sampleRate: 8000,
            channels: 1,
            color: WavNoiseColor.pink,
            seed: 3,
          ),
        ),
      );
      expect(
        generateNoiseWav(
          durationSeconds: 0.02,
          sampleRate: 8000,
          channels: 1,
          color: WavNoiseColor.pink,
          seed: 3,
        ),
        isNot(
          generateNoiseWav(
            durationSeconds: 0.02,
            sampleRate: 8000,
            channels: 1,
            color: WavNoiseColor.brown,
            seed: 3,
          ),
        ),
      );

      final silent = generateNoiseWav(
        durationSeconds: 0.01,
        sampleRate: 8000,
        amplitude: 0,
        seed: 5,
      );
      expect(decode16(silent).every((sample) => sample == 0), isTrue);

      final eightBit = generateNoiseWav(
        durationSeconds: 0.01,
        sampleRate: 8000,
        channels: 1,
        bitsPerSample: 8,
        amplitude: 0.5,
        seed: 11,
      );
      expect(inspectWav(eightBit).bitsPerSample, 8);
      expect(eightBit.length, 44 + 80);
      expect(eightBit.sublist(44).every((b) => b >= 64 && b <= 192), isTrue);

      expect(() => generateNoiseWav(durationSeconds: 0), throwsArgumentError);
      expect(() => generateNoiseWav(durationSeconds: 301), throwsArgumentError);
      expect(
        () => generateNoiseWav(durationSeconds: double.nan),
        throwsArgumentError,
      );
      expect(() => generateNoiseWav(sampleRate: 0), throwsArgumentError);
      expect(() => generateNoiseWav(sampleRate: 1000001), throwsArgumentError);
      expect(() => generateNoiseWav(channels: 0), throwsArgumentError);
      expect(() => generateNoiseWav(channels: 3), throwsArgumentError);
      expect(() => generateNoiseWav(bitsPerSample: 12), throwsArgumentError);
      expect(() => generateNoiseWav(amplitude: -0.1), throwsArgumentError);
      expect(() => generateNoiseWav(amplitude: 1.1), throwsArgumentError);
      expect(
        () => generateNoiseWav(amplitude: double.nan),
        throwsArgumentError,
      );
      expect(
        () => generateNoiseWav(durationSeconds: 0.0001, sampleRate: 1),
        throwsArgumentError,
      );
    });
    test('bitcrushes PCM and float WAV audio', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final original = buildWav(
        sampleRate: 8000,
        data: encode16(const [0, 4096, 16384, -4096, -16384]),
      );
      final crushed = applyWavBitcrusher(original, bits: 1, sampleHold: 1);
      final info = inspectWav(crushed);
      expect(info.audioFormat, 1);
      expect(info.sampleRate, 8000);
      expect(info.bitsPerSample, 16);
      expect(info.frameCount, 5);
      expect(decode16(crushed), [32767, 32767, 32767, -32767, -32767]);

      final dry = applyWavBitcrusher(original, bits: 1, sampleHold: 4, mix: 0);
      expect(dry, original);
      expect(identical(dry, original), isFalse);

      final heldInput = buildWav(
        sampleRate: 8000,
        data: encode16(const [1000, 2000, 3000, 4000]),
      );
      final held = applyWavBitcrusher(heldInput, bits: 16, sampleHold: 2);
      final heldSamples = decode16(held);
      expect(heldSamples[0], heldSamples[1]);
      expect(heldSamples[2], heldSamples[3]);
      expect(heldSamples[0], closeTo(1000, 2));
      expect(heldSamples[2], closeTo(3000, 2));

      final stereoInput = buildWav(
        sampleRate: 8000,
        channels: 2,
        data: encode16(const [1000, -1000, 2000, -2000]),
      );
      final stereo = applyWavBitcrusher(stereoInput, bits: 16, sampleHold: 2);
      expect(inspectWav(stereo).channels, 2);
      final stereoSamples = decode16(stereo);
      expect(stereoSamples[0], stereoSamples[2]);
      expect(stereoSamples[1], stereoSamples[3]);
      expect(stereoSamples[0], closeTo(1000, 2));
      expect(stereoSamples[1], closeTo(-1000, 2));

      final mixed = applyWavBitcrusher(
        original,
        bits: 1,
        sampleHold: 1,
        mix: 0.5,
      );
      final mixedSamples = decode16(mixed);
      expect(mixedSamples[0], greaterThan(0));
      expect(mixedSamples[0], lessThan(32767));
      expect(mixedSamples[2], greaterThan(16384));
      expect(mixedSamples[2], lessThan(32767));

      final many = buildWav(
        sampleRate: 8000,
        data: encode16([for (var i = 0; i < 64; i++) (i * 512) - 16000]),
      );
      final fourBit = applyWavBitcrusher(many, bits: 4);
      final distinct = decode16(fourBit).toSet();
      expect(distinct.length, lessThanOrEqualTo(16));
      expect(distinct.length, greaterThan(1));

      final floatData = ByteData(8);
      floatData.setFloat32(0, 0.75, Endian.little);
      floatData.setFloat32(4, -0.75, Endian.little);
      final floatInput = buildWav(
        sampleRate: 8000,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatOutput = applyWavBitcrusher(
        floatInput,
        bits: 1,
        sampleHold: 1,
      );
      expect(inspectWav(floatOutput).audioFormat, 3);
      final floatView = ByteData.sublistView(floatOutput, 44);
      expect(floatView.getFloat32(0, Endian.little), closeTo(1.0, 1e-5));
      expect(floatView.getFloat32(4, Endian.little), closeTo(-1.0, 1e-5));

      expect(() => applyWavBitcrusher(original, bits: 0), throwsArgumentError);
      expect(() => applyWavBitcrusher(original, bits: 17), throwsArgumentError);
      expect(
        () => applyWavBitcrusher(original, sampleHold: 0),
        throwsArgumentError,
      );
      expect(
        () => applyWavBitcrusher(original, sampleHold: 65),
        throwsArgumentError,
      );
      expect(
        () => applyWavBitcrusher(original, mix: -0.1),
        throwsArgumentError,
      );
      expect(() => applyWavBitcrusher(original, mix: 1.1), throwsArgumentError);
      expect(
        () => applyWavBitcrusher(original, mix: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavBitcrusher(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavBitcrusher(
          buildWav(formatTag: 2, data: const [1, 2, 3, 4]),
        ),
        throwsFormatException,
      );
      expect(
        () => applyWavBitcrusher(
          buildWav(bits: 64, data: List<int>.filled(8, 0)),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavBitcrusher(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('applies ring modulation to PCM and float WAV audio', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final input = buildWav(
        sampleRate: 800,
        data: encode16(List<int>.filled(8, 16384)),
      );
      final modulated = applyWavRingModulator(input, frequencyHz: 100);
      final info = inspectWav(modulated);
      expect(info.audioFormat, 1);
      expect(info.sampleRate, 800);
      expect(info.frameCount, 8);
      expect(decode16(modulated), [
        0,
        11585,
        16384,
        11585,
        0,
        -11585,
        -16384,
        -11585,
      ]);

      final dry = applyWavRingModulator(input, frequencyHz: 100, mix: 0);
      expect(dry, input);
      expect(identical(dry, input), isFalse);

      final halfMix = applyWavRingModulator(input, frequencyHz: 100, mix: 0.5);
      final halfSamples = decode16(halfMix);
      expect(halfSamples[0], closeTo(8192, 2));
      expect(halfSamples[2], closeTo(16384, 2));
      expect(halfSamples[4], closeTo(8192, 2));

      final stereoInput = buildWav(
        sampleRate: 800,
        channels: 2,
        data: encode16(const [
          16384,
          -16384,
          16384,
          -16384,
          16384,
          -16384,
          16384,
          -16384,
        ]),
      );
      final stereo = applyWavRingModulator(stereoInput, frequencyHz: 100);
      expect(inspectWav(stereo).channels, 2);
      final stereoSamples = decode16(stereo);
      expect(stereoSamples[0], closeTo(0, 2));
      expect(stereoSamples[1], closeTo(0, 2));
      expect(stereoSamples[2], closeTo(11585, 2));
      expect(stereoSamples[3], closeTo(-11585, 2));
      expect(stereoSamples[4], closeTo(16384, 2));
      expect(stereoSamples[5], closeTo(-16384, 2));

      final floatData = ByteData(16);
      for (var i = 0; i < 4; i++) {
        floatData.setFloat32(i * 4, 0.5, Endian.little);
      }
      final floatInput = buildWav(
        sampleRate: 800,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatOutput = applyWavRingModulator(floatInput, frequencyHz: 100);
      expect(inspectWav(floatOutput).audioFormat, 3);
      final floatView = ByteData.sublistView(floatOutput, 44);
      expect(floatView.getFloat32(0, Endian.little), closeTo(0, 1e-5));
      expect(floatView.getFloat32(4, Endian.little), closeTo(0.35355339, 1e-5));
      expect(floatView.getFloat32(8, Endian.little), closeTo(0.5, 1e-5));

      expect(
        () => applyWavRingModulator(input, frequencyHz: 0),
        throwsArgumentError,
      );
      expect(
        () => applyWavRingModulator(input, frequencyHz: -10),
        throwsArgumentError,
      );
      expect(
        () => applyWavRingModulator(input, frequencyHz: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavRingModulator(input, frequencyHz: 400),
        throwsArgumentError,
      );
      expect(
        () => applyWavRingModulator(input, frequencyHz: 500),
        throwsArgumentError,
      );
      expect(
        () => applyWavRingModulator(input, mix: -0.1),
        throwsArgumentError,
      );
      expect(() => applyWavRingModulator(input, mix: 1.1), throwsArgumentError);
      expect(
        () => applyWavRingModulator(input, mix: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavRingModulator(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavRingModulator(
          buildWav(formatTag: 2, data: const [1, 2, 3, 4]),
        ),
        throwsFormatException,
      );
      expect(
        () => applyWavRingModulator(
          buildWav(bits: 64, data: List<int>.filled(8, 0)),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavRingModulator(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('distorts PCM and float WAV audio with soft and hard clipping', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final input = buildWav(
        sampleRate: 8000,
        data: encode16(const [16384, -16384, 0, 8192]),
      );
      final soft = applyWavDistortion(input, driveDb: 12);
      expect(inspectWav(soft).audioFormat, 1);
      expect(inspectWav(soft).frameCount, 4);
      final softSamples = decode16(soft);
      expect(softSamples[0], closeTo(21810, 2));
      expect(softSamples[1], closeTo(-21810, 2));
      expect(softSamples[2], 0);
      expect(softSamples[3], closeTo(16345, 2));

      final hard = applyWavDistortion(
        buildWav(sampleRate: 8000, data: encode16(const [16384, -16384, 0])),
        driveDb: 12,
        mode: WavDistortionMode.hardClip,
      );
      expect(decode16(hard), [32767, -32767, 0]);

      final driveZero = applyWavDistortion(
        input,
        driveDb: 0,
        mode: WavDistortionMode.softClip,
      );
      expect(decode16(driveZero).first, closeTo(10922, 2));

      final halfMix = applyWavDistortion(
        buildWav(sampleRate: 8000, data: encode16(const [16384])),
        driveDb: 12,
        mode: WavDistortionMode.hardClip,
        mix: 0.5,
      );
      expect(decode16(halfMix).single, closeTo(24575, 2));

      final dry = applyWavDistortion(input, driveDb: 24, mix: 0);
      expect(dry, input);
      expect(identical(dry, input), isFalse);

      final stereoInput = buildWav(
        sampleRate: 8000,
        channels: 2,
        data: encode16(const [16384, -16384]),
      );
      final stereo = applyWavDistortion(
        stereoInput,
        driveDb: 12,
        mode: WavDistortionMode.hardClip,
      );
      expect(inspectWav(stereo).channels, 2);
      expect(decode16(stereo), [32767, -32767]);

      final floatData = ByteData(8);
      floatData.setFloat32(0, 0.5, Endian.little);
      floatData.setFloat32(4, -0.5, Endian.little);
      final floatInput = buildWav(
        sampleRate: 8000,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatOutput = applyWavDistortion(
        floatInput,
        driveDb: 12,
        mode: WavDistortionMode.hardClip,
      );
      expect(inspectWav(floatOutput).audioFormat, 3);
      final floatView = ByteData.sublistView(floatOutput, 44);
      expect(floatView.getFloat32(0, Endian.little), closeTo(1.0, 1e-5));
      expect(floatView.getFloat32(4, Endian.little), closeTo(-1.0, 1e-5));

      expect(() => applyWavDistortion(input, driveDb: -1), throwsArgumentError);
      expect(() => applyWavDistortion(input, driveDb: 49), throwsArgumentError);
      expect(
        () => applyWavDistortion(input, driveDb: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavDistortion(input, mix: -0.1), throwsArgumentError);
      expect(() => applyWavDistortion(input, mix: 1.1), throwsArgumentError);
      expect(
        () => applyWavDistortion(input, mix: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavDistortion(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavDistortion(
          buildWav(formatTag: 2, data: const [1, 2, 3, 4]),
        ),
        throwsFormatException,
      );
      expect(
        () => applyWavDistortion(
          buildWav(bits: 64, data: List<int>.filled(8, 0)),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavDistortion(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('applies a modulated-delay chorus to PCM and float WAV audio', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final impulse = buildWav(
        sampleRate: 1000,
        data: encode16(const [16384, 0, 0, 0, 0, 0, 0, 0]),
      );
      final delayed = applyWavChorus(
        impulse,
        rateHz: 1,
        depthMs: 0,
        delayMs: 2,
        mix: 1,
      );
      final info = inspectWav(delayed);
      expect(info.audioFormat, 1);
      expect(info.sampleRate, 1000);
      expect(info.frameCount, 8);
      expect(decode16(delayed), [0, 0, 16384, 0, 0, 0, 0, 0]);

      final dry = applyWavChorus(impulse, delayMs: 5, mix: 0);
      expect(dry, impulse);
      expect(identical(dry, impulse), isFalse);

      final ramp = buildWav(
        sampleRate: 1000,
        data: encode16([for (var i = 0; i < 64; i++) (i * 300) - 9000]),
      );
      final modulated = applyWavChorus(
        ramp,
        rateHz: 2,
        depthMs: 3,
        delayMs: 6,
        mix: 1,
      );
      final modulatedAgain = applyWavChorus(
        ramp,
        rateHz: 2,
        depthMs: 3,
        delayMs: 6,
        mix: 1,
      );
      expect(modulatedAgain, modulated);
      final modulatedSamples = decode16(modulated);
      expect(modulatedSamples.length, 64);
      expect(modulatedSamples.sublist(0, 3), [0, 0, 0]);
      expect(modulated, isNot(ramp));

      final stereoFrames = <int>[];
      for (var i = 0; i < 16; i++) {
        stereoFrames
          ..add(12000)
          ..add(-12000);
      }
      final stereoInput = buildWav(
        sampleRate: 1000,
        channels: 2,
        data: encode16(stereoFrames),
      );
      final stereo = applyWavChorus(
        stereoInput,
        rateHz: 1,
        depthMs: 0,
        delayMs: 2,
        mix: 1,
      );
      expect(inspectWav(stereo).channels, 2);
      final stereoSamples = decode16(stereo);
      expect(stereoSamples[0], 0);
      expect(stereoSamples[1], 0);
      expect(stereoSamples[10], closeTo(12000, 2));
      expect(stereoSamples[11], closeTo(-12000, 2));

      final floatData = ByteData(16);
      for (var i = 0; i < 4; i++) {
        floatData.setFloat32(i * 4, 0.5, Endian.little);
      }
      final floatInput = buildWav(
        sampleRate: 1000,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatOutput = applyWavChorus(
        floatInput,
        rateHz: 1,
        depthMs: 0,
        delayMs: 1,
        mix: 1,
      );
      expect(inspectWav(floatOutput).audioFormat, 3);
      final floatView = ByteData.sublistView(floatOutput, 44);
      expect(floatView.getFloat32(0, Endian.little), closeTo(0, 1e-6));
      expect(floatView.getFloat32(4, Endian.little), closeTo(0.5, 1e-6));
      expect(floatView.getFloat32(8, Endian.little), closeTo(0.5, 1e-6));

      expect(() => applyWavChorus(impulse, rateHz: 0), throwsArgumentError);
      expect(() => applyWavChorus(impulse, rateHz: -1), throwsArgumentError);
      expect(() => applyWavChorus(impulse, rateHz: 20.1), throwsArgumentError);
      expect(
        () => applyWavChorus(impulse, rateHz: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavChorus(impulse, depthMs: -1), throwsArgumentError);
      expect(() => applyWavChorus(impulse, depthMs: 20.1), throwsArgumentError);
      expect(
        () => applyWavChorus(impulse, depthMs: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavChorus(impulse, delayMs: -1), throwsArgumentError);
      expect(
        () => applyWavChorus(impulse, delayMs: 100.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavChorus(impulse, delayMs: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavChorus(impulse, mix: -0.1), throwsArgumentError);
      expect(() => applyWavChorus(impulse, mix: 1.1), throwsArgumentError);
      expect(
        () => applyWavChorus(impulse, mix: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavChorus(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavChorus(buildWav(formatTag: 2, data: const [1, 2, 3, 4])),
        throwsFormatException,
      );
      expect(
        () => applyWavChorus(buildWav(bits: 64, data: List<int>.filled(8, 0))),
        throwsArgumentError,
      );
      expect(
        () => applyWavChorus(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('widens and narrows stereo WAV audio with mid/side processing', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final input = buildWav(
        sampleRate: 8000,
        channels: 2,
        data: encode16(const [16384, -16384]),
      );
      final wide = applyWavStereoWidener(input, width: 2);
      final info = inspectWav(wide);
      expect(info.audioFormat, 1);
      expect(info.channels, 2);
      expect(info.frameCount, 1);
      expect(decode16(wide), [32767, -32767]);

      final asymmetric = buildWav(
        sampleRate: 8000,
        channels: 2,
        data: encode16(const [16384, 8192]),
      );
      final mono = applyWavStereoWidener(asymmetric, width: 0);
      final monoSamples = decode16(mono);
      expect(monoSamples[0], closeTo(12288, 2));
      expect(monoSamples[1], closeTo(12288, 2));
      expect(monoSamples[0], monoSamples[1]);

      final half = applyWavStereoWidener(asymmetric, width: 0.5);
      final halfSamples = decode16(half);
      expect(halfSamples[0], closeTo(14336, 2));
      expect(halfSamples[1], closeTo(10240, 2));

      final unchanged = applyWavStereoWidener(asymmetric, width: 1);
      expect(unchanged, asymmetric);
      expect(identical(unchanged, asymmetric), isFalse);

      final floatData = ByteData(8);
      floatData.setFloat32(0, 0.5, Endian.little);
      floatData.setFloat32(4, -0.5, Endian.little);
      final floatInput = buildWav(
        sampleRate: 8000,
        channels: 2,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatOutput = applyWavStereoWidener(floatInput, width: 2);
      expect(inspectWav(floatOutput).audioFormat, 3);
      final floatView = ByteData.sublistView(floatOutput, 44);
      expect(floatView.getFloat32(0, Endian.little), closeTo(1.0, 1e-5));
      expect(floatView.getFloat32(4, Endian.little), closeTo(-1.0, 1e-5));

      expect(
        () => applyWavStereoWidener(input, width: -0.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavStereoWidener(input, width: 2.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavStereoWidener(input, width: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavStereoWidener(
          buildWav(sampleRate: 8000, data: encode16(const [1000, 2000])),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavStereoWidener(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavStereoWidener(
          buildWav(formatTag: 2, data: const [1, 2, 3, 4]),
        ),
        throwsFormatException,
      );
      expect(
        () => applyWavStereoWidener(
          buildWav(bits: 64, data: List<int>.filled(8, 0)),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavStereoWidener(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('peak-limits WAV audio with ceiling and release controls', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final quiet = buildWav(
        sampleRate: 1000,
        data: encode16(const [1000, -2000, 512]),
      );
      final limitedQuiet = applyWavLimiter(quiet, ceilingDb: -1);
      final quietSamples = decode16(limitedQuiet);
      expect(quietSamples[0], closeTo(1000, 1));
      expect(quietSamples[1], closeTo(-2000, 1));
      expect(quietSamples[2], closeTo(512, 1));

      final loud = buildWav(
        sampleRate: 1000,
        data: encode16(const [32767, -32767, 20000]),
      );
      final limitedLoud = applyWavLimiter(loud, ceilingDb: -6, releaseMs: 0);
      final loudSamples = decode16(limitedLoud);
      expect(loudSamples[0], closeTo(16422, 2));
      expect(loudSamples[1], closeTo(-16422, 2));
      expect(loudSamples[2], closeTo(16422, 2));
      expect(inspectWav(limitedLoud).frameCount, 3);

      final stereo = applyWavLimiter(
        buildWav(
          sampleRate: 1000,
          channels: 2,
          data: encode16(const [16384, 32767]),
        ),
        ceilingDb: -6,
        releaseMs: 0,
      );
      expect(inspectWav(stereo).channels, 2);
      final stereoSamples = decode16(stereo);
      expect(stereoSamples[0], closeTo(8211, 2));
      expect(stereoSamples[1], closeTo(16422, 2));

      final releaseInput = buildWav(
        sampleRate: 1000,
        data: encode16([
          ...List<int>.filled(5, 32767),
          ...List<int>.filled(20, 8192),
        ]),
      );
      final released = applyWavLimiter(
        releaseInput,
        ceilingDb: -6,
        releaseMs: 50,
      );
      final releaseSamples = decode16(released);
      expect(releaseSamples[4], closeTo(16422, 2));
      expect(releaseSamples[5], lessThan(releaseSamples[6]));
      expect(releaseSamples[6], lessThan(8192));
      expect(releaseSamples[24], greaterThan(releaseSamples[5]));
      expect(releaseSamples[5], greaterThan(0));

      final instantRelease = applyWavLimiter(
        buildWav(sampleRate: 1000, data: encode16(const [32767, 8192])),
        ceilingDb: -6,
        releaseMs: 0,
      );
      final instantSamples = decode16(instantRelease);
      expect(instantSamples[0], closeTo(16422, 2));
      expect(instantSamples[1], closeTo(8192, 2));

      final floatData = ByteData(8);
      floatData.setFloat32(0, 0.9, Endian.little);
      floatData.setFloat32(4, -0.9, Endian.little);
      final floatInput = buildWav(
        sampleRate: 8000,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatOutput = applyWavLimiter(floatInput, ceilingDb: -6);
      expect(inspectWav(floatOutput).audioFormat, 3);
      final floatView = ByteData.sublistView(floatOutput, 44);
      final ceiling = math.pow(10, -6 / 20).toDouble();
      expect(floatView.getFloat32(0, Endian.little), closeTo(ceiling, 1e-4));
      expect(floatView.getFloat32(4, Endian.little), closeTo(-ceiling, 1e-4));

      expect(
        () => applyWavLimiter(loud, ceilingDb: -60.1),
        throwsArgumentError,
      );
      expect(() => applyWavLimiter(loud, ceilingDb: 0.1), throwsArgumentError);
      expect(
        () => applyWavLimiter(loud, ceilingDb: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavLimiter(loud, releaseMs: -1), throwsArgumentError);
      expect(() => applyWavLimiter(loud, releaseMs: 2001), throwsArgumentError);
      expect(
        () => applyWavLimiter(loud, releaseMs: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavLimiter(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavLimiter(buildWav(formatTag: 2, data: const [1, 2, 3, 4])),
        throwsFormatException,
      );
      expect(
        () => applyWavLimiter(buildWav(bits: 64, data: List<int>.filled(8, 0))),
        throwsArgumentError,
      );
      expect(
        () => applyWavLimiter(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('applies feedback flanging to PCM and float WAV audio', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final impulse = buildWav(
        sampleRate: 1000,
        data: encode16(const [16384, 0, 0, 0, 0, 0, 0, 0]),
      );
      final delayed = applyWavFlanger(
        impulse,
        rateHz: 1,
        depthMs: 0,
        delayMs: 2,
        feedback: 0,
        mix: 1,
      );
      final info = inspectWav(delayed);
      expect(info.audioFormat, 1);
      expect(info.sampleRate, 1000);
      expect(info.frameCount, 8);
      expect(decode16(delayed), [0, 0, 16384, 0, 0, 0, 0, 0]);

      final echoed = applyWavFlanger(
        impulse,
        rateHz: 1,
        depthMs: 0,
        delayMs: 2,
        feedback: 0.5,
        mix: 1,
      );
      final echoedSamples = decode16(echoed);
      expect(echoedSamples[2], closeTo(16384, 2));
      expect(echoedSamples[4], closeTo(8192, 2));
      expect(echoedSamples[6], closeTo(4096, 2));
      expect(echoedSamples[1], 0);

      final dry = applyWavFlanger(impulse, delayMs: 5, mix: 0);
      expect(dry, impulse);
      expect(identical(dry, impulse), isFalse);

      final ramp = buildWav(
        sampleRate: 1000,
        data: encode16([for (var i = 0; i < 64; i++) (i * 300) - 9000]),
      );
      final modulated = applyWavFlanger(
        ramp,
        rateHz: 0.5,
        depthMs: 2,
        delayMs: 3,
        feedback: 0.3,
        mix: 1,
      );
      final modulatedAgain = applyWavFlanger(
        ramp,
        rateHz: 0.5,
        depthMs: 2,
        delayMs: 3,
        feedback: 0.3,
        mix: 1,
      );
      expect(modulatedAgain, modulated);
      final modulatedSamples = decode16(modulated);
      expect(modulatedSamples.length, 64);
      expect(modulatedSamples[0], 0);
      expect(modulated, isNot(ramp));

      final stereoFrames = <int>[];
      for (var i = 0; i < 8; i++) {
        stereoFrames
          ..add(i == 0 ? 16384 : 0)
          ..add(i == 0 ? -16384 : 0);
      }
      final stereoInput = buildWav(
        sampleRate: 1000,
        channels: 2,
        data: encode16(stereoFrames),
      );
      final stereo = applyWavFlanger(
        stereoInput,
        rateHz: 1,
        depthMs: 0,
        delayMs: 2,
        feedback: 0,
        mix: 1,
      );
      expect(inspectWav(stereo).channels, 2);
      final stereoSamples = decode16(stereo);
      expect(stereoSamples[4], closeTo(16384, 2));
      expect(stereoSamples[5], closeTo(-16384, 2));

      final floatData = ByteData(16);
      for (var i = 0; i < 4; i++) {
        floatData.setFloat32(i * 4, i == 0 ? 0.5 : 0.0, Endian.little);
      }
      final floatInput = buildWav(
        sampleRate: 1000,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatOutput = applyWavFlanger(
        floatInput,
        rateHz: 1,
        depthMs: 0,
        delayMs: 1,
        feedback: 0,
        mix: 1,
      );
      expect(inspectWav(floatOutput).audioFormat, 3);
      final floatView = ByteData.sublistView(floatOutput, 44);
      expect(floatView.getFloat32(0, Endian.little), closeTo(0, 1e-6));
      expect(floatView.getFloat32(4, Endian.little), closeTo(0.5, 1e-6));

      expect(() => applyWavFlanger(impulse, rateHz: 0), throwsArgumentError);
      expect(() => applyWavFlanger(impulse, rateHz: -1), throwsArgumentError);
      expect(() => applyWavFlanger(impulse, rateHz: 20.1), throwsArgumentError);
      expect(
        () => applyWavFlanger(impulse, rateHz: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavFlanger(impulse, depthMs: -1), throwsArgumentError);
      expect(
        () => applyWavFlanger(impulse, depthMs: 20.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavFlanger(impulse, depthMs: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavFlanger(impulse, delayMs: -1), throwsArgumentError);
      expect(
        () => applyWavFlanger(impulse, delayMs: 50.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavFlanger(impulse, delayMs: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavFlanger(impulse, feedback: -0.96),
        throwsArgumentError,
      );
      expect(
        () => applyWavFlanger(impulse, feedback: 0.96),
        throwsArgumentError,
      );
      expect(
        () => applyWavFlanger(impulse, feedback: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavFlanger(impulse, mix: -0.1), throwsArgumentError);
      expect(() => applyWavFlanger(impulse, mix: 1.1), throwsArgumentError);
      expect(
        () => applyWavFlanger(impulse, mix: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavFlanger(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavFlanger(buildWav(formatTag: 2, data: const [1, 2, 3, 4])),
        throwsFormatException,
      );
      expect(
        () => applyWavFlanger(buildWav(bits: 64, data: List<int>.filled(8, 0))),
        throwsArgumentError,
      );
      expect(
        () => applyWavFlanger(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('filters WAV audio with low-pass and high-pass modes', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final dc = buildWav(
        sampleRate: 8000,
        data: encode16(List<int>.filled(30, 16384)),
      );
      final lowPass = applyWavFilter(dc, cutoffHz: 1000);
      final lpSamples = decode16(lowPass);
      expect(inspectWav(lowPass).frameCount, 30);
      expect(lpSamples.first, closeTo(7207, 3));
      expect(lpSamples.last, closeTo(16384, 5));

      final highPass = applyWavFilter(
        dc,
        mode: WavFilterMode.highPass,
        cutoffHz: 1000,
      );
      final hpSamples = decode16(highPass);
      expect(hpSamples.first, closeTo(9176, 3));
      expect(hpSamples.last, closeTo(0, 5));

      final alternating = buildWav(
        sampleRate: 8000,
        data: encode16([
          for (var i = 0; i < 30; i++) i.isEven ? 16384 : -16384,
        ]),
      );
      final lowPassAlt = decode16(applyWavFilter(alternating, cutoffHz: 200));
      expect(lowPassAlt.every((sample) => sample.abs() < 3000), isTrue);
      final highPassAlt = decode16(
        applyWavFilter(
          alternating,
          mode: WavFilterMode.highPass,
          cutoffHz: 200,
        ),
      );
      expect(highPassAlt.last.abs(), greaterThan(12000));

      final stereoFrames = <int>[];
      for (var i = 0; i < 30; i++) {
        stereoFrames
          ..add(16384)
          ..add(-16384);
      }
      final stereo = applyWavFilter(
        buildWav(sampleRate: 8000, channels: 2, data: encode16(stereoFrames)),
        cutoffHz: 1000,
      );
      expect(inspectWav(stereo).channels, 2);
      final stereoSamples = decode16(stereo);
      expect(stereoSamples[58], closeTo(16384, 5));
      expect(stereoSamples[59], closeTo(-16384, 5));

      final floatData = ByteData(30 * 4);
      for (var i = 0; i < 30; i++) {
        floatData.setFloat32(i * 4, 0.5, Endian.little);
      }
      final floatInput = buildWav(
        sampleRate: 1000,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatOutput = applyWavFilter(floatInput, cutoffHz: 400);
      expect(inspectWav(floatOutput).audioFormat, 3);
      final floatView = ByteData.sublistView(floatOutput, 44);
      expect(floatView.getFloat32(29 * 4, Endian.little), closeTo(0.5, 1e-4));

      expect(() => applyWavFilter(dc, cutoffHz: 0), throwsArgumentError);
      expect(() => applyWavFilter(dc, cutoffHz: -1), throwsArgumentError);
      expect(
        () => applyWavFilter(dc, cutoffHz: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavFilter(dc, cutoffHz: 4000), throwsArgumentError);
      expect(() => applyWavFilter(dc, cutoffHz: 5000), throwsArgumentError);
      expect(
        () => applyWavFilter(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavFilter(buildWav(formatTag: 2, data: const [1, 2, 3, 4])),
        throwsFormatException,
      );
      expect(
        () => applyWavFilter(buildWav(bits: 64, data: List<int>.filled(8, 0))),
        throwsArgumentError,
      );
      expect(
        () => applyWavFilter(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('applies room reverb to WAV audio', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final impulse = List<int>.filled(2000, 0)..[0] = 20000;
      final dry = buildWav(sampleRate: 44100, data: encode16(impulse));
      final dryCopy = applyWavReverb(dry, mix: 0);
      expect(dryCopy, orderedEquals(dry));
      expect(identical(dryCopy, dry), isFalse);

      final wet = applyWavReverb(dry, roomSize: 0.7, damping: 0.5, mix: 0.5);
      final samples = decode16(wet);
      expect(samples.length, 2000);
      expect(samples[0], closeTo(10000, 2));
      expect(samples.sublist(1, 1116).every((sample) => sample == 0), isTrue);
      expect(samples.sublist(1116).any((sample) => sample != 0), isTrue);

      final stereoData = <int>[];
      for (var frame = 0; frame < 2000; frame++) {
        final left = frame == 0 ? 20000 : 0;
        stereoData.addAll([left & 0xFF, (left >> 8) & 0xFF, 0, 0]);
      }
      final stereoWet = applyWavReverb(
        buildWav(sampleRate: 44100, channels: 2, data: stereoData),
        mix: 0.5,
      );
      final stereoView = ByteData.sublistView(
        Uint8List.fromList(stereoWet.sublist(44)),
      );
      var leftTail = false;
      for (var frame = 0; frame < 2000; frame++) {
        final offset = frame * 4;
        expect(stereoView.getInt16(offset + 2, Endian.little), 0);
        if (frame >= 1116 && stereoView.getInt16(offset, Endian.little) != 0) {
          leftTail = true;
        }
      }
      expect(leftTail, isTrue);

      List<int> encodeFloat32(List<double> samples) {
        final data = ByteData(samples.length * 4);
        for (var i = 0; i < samples.length; i++) {
          data.setFloat32(i * 4, samples[i], Endian.little);
        }
        return data.buffer.asUint8List();
      }

      final floatImpulse = List<double>.filled(300, 0)..[0] = 0.8;
      final floatWav = buildWav(
        sampleRate: 8000,
        bits: 32,
        formatTag: 3,
        data: encodeFloat32(floatImpulse),
      );
      final floatWet = applyWavReverb(floatWav, mix: 0.5);
      expect(inspectWav(floatWet).formatName, 'IEEE Float');
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatWet.sublist(44)),
      );
      expect(floatView.getFloat32(0, Endian.little), closeTo(0.4, 1e-4));
      var floatTail = false;
      for (var frame = 202; frame < 300; frame++) {
        if (floatView.getFloat32(frame * 4, Endian.little).abs() > 1e-6) {
          floatTail = true;
        }
      }
      expect(floatTail, isTrue);

      expect(() => applyWavReverb(dry, roomSize: -0.1), throwsArgumentError);
      expect(() => applyWavReverb(dry, roomSize: 0.96), throwsArgumentError);
      expect(
        () => applyWavReverb(dry, roomSize: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavReverb(dry, damping: -0.1), throwsArgumentError);
      expect(() => applyWavReverb(dry, damping: 1.1), throwsArgumentError);
      expect(
        () => applyWavReverb(dry, damping: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavReverb(dry, mix: -0.1), throwsArgumentError);
      expect(() => applyWavReverb(dry, mix: 1.1), throwsArgumentError);
      expect(() => applyWavReverb(dry, mix: double.nan), throwsArgumentError);
      expect(
        () => applyWavReverb(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavReverb(buildWav(formatTag: 2, data: const [1, 2, 3, 4])),
        throwsFormatException,
      );
      expect(
        () => applyWavReverb(buildWav(bits: 64, data: List<int>.filled(8, 0))),
        throwsArgumentError,
      );
      expect(
        () => applyWavReverb(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('removes and isolates stereo center channel', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> frameData(List<List<int>> frames) => [
        for (final frame in frames) ...[
          frame[0] & 0xFF,
          (frame[0] >> 8) & 0xFF,
          frame[1] & 0xFF,
          (frame[1] >> 8) & 0xFF,
        ],
      ];
      int channelSample(Uint8List wav, int frame, int channel) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return view.getInt16(frame * 4 + channel * 2, Endian.little);
      }

      final frames = <List<int>>[
        [20000, 20000],
        [10000, -10000],
        [30000, 10000],
        for (var i = 0; i < 10; i++) [0, 0],
      ];
      final stereo = buildWav(
        sampleRate: 44100,
        channels: 2,
        data: frameData(frames),
      );
      final removed = applyWavVocalRemover(stereo);
      expect(channelSample(removed, 0, 0), closeTo(0, 1));
      expect(channelSample(removed, 0, 1), closeTo(0, 1));
      expect(channelSample(removed, 1, 0), closeTo(10000, 2));
      expect(channelSample(removed, 1, 1), closeTo(10000, 2));
      expect(channelSample(removed, 2, 0), closeTo(10000, 2));
      expect(channelSample(removed, 2, 1), closeTo(10000, 2));
      for (var frame = 0; frame < frames.length; frame++) {
        expect(
          channelSample(removed, frame, 0),
          channelSample(removed, frame, 1),
        );
      }

      final isolated = applyWavVocalRemover(stereo, mode: 'isolate');
      expect(channelSample(isolated, 0, 0), closeTo(20000, 2));
      expect(channelSample(isolated, 1, 0), closeTo(0, 1));
      expect(channelSample(isolated, 2, 0), closeTo(20000, 2));

      final half = applyWavVocalRemover(stereo, strength: 0.5);
      expect(channelSample(half, 0, 0), closeTo(10000, 2));
      expect(channelSample(half, 1, 0), closeTo(5000, 2));
      expect(channelSample(half, 2, 0), closeTo(15000, 2));

      final dryRemoval = applyWavVocalRemover(stereo, strength: 0);
      expect(channelSample(dryRemoval, 0, 0), closeTo(20000, 2));
      expect(channelSample(dryRemoval, 1, 0), closeTo(0, 1));
      expect(channelSample(dryRemoval, 2, 0), closeTo(20000, 2));

      List<int> encodeFloat32(List<List<double>> frames) {
        final data = ByteData(frames.length * 8);
        for (var i = 0; i < frames.length; i++) {
          data.setFloat32(i * 8, frames[i][0], Endian.little);
          data.setFloat32(i * 8 + 4, frames[i][1], Endian.little);
        }
        return data.buffer.asUint8List();
      }

      final floatWav = buildWav(
        sampleRate: 8000,
        channels: 2,
        bits: 32,
        formatTag: 3,
        data: encodeFloat32([
          [0.8, 0.8],
          [0.6, -0.2],
        ]),
      );
      final floatRemoved = applyWavVocalRemover(floatWav);
      expect(inspectWav(floatRemoved).formatName, 'IEEE Float');
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatRemoved.sublist(44)),
      );
      expect(floatView.getFloat32(0, Endian.little), closeTo(0, 1e-6));
      expect(floatView.getFloat32(4, Endian.little), closeTo(0, 1e-6));
      expect(floatView.getFloat32(8, Endian.little), closeTo(0.4, 1e-5));
      expect(floatView.getFloat32(12, Endian.little), closeTo(0.4, 1e-5));

      expect(
        () => applyWavVocalRemover(
          buildWav(data: encode16(const [1000, 1000, 1000, 1000])),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavVocalRemover(stereo, mode: 'nope'),
        throwsArgumentError,
      );
      expect(
        () => applyWavVocalRemover(stereo, strength: -0.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavVocalRemover(stereo, strength: 1.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavVocalRemover(stereo, strength: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavVocalRemover(buildWav(channels: 2, data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavVocalRemover(
          buildWav(channels: 2, formatTag: 2, data: const [1, 2, 3, 4]),
        ),
        throwsFormatException,
      );
      expect(
        () => applyWavVocalRemover(
          buildWav(channels: 2, bits: 64, data: List<int>.filled(16, 0)),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavVocalRemover(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('applies modulated allpass phaser to WAV audio', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final silence = buildWav(
        sampleRate: 44100,
        data: encode16(List<int>.filled(2000, 0)),
      );
      final silenceCopy = applyWavPhaser(silence, mix: 0);
      expect(silenceCopy, orderedEquals(silence));
      expect(identical(silenceCopy, silence), isFalse);
      final silentOutput = decode16(applyWavPhaser(silence));
      expect(silentOutput.every((sample) => sample == 0), isTrue);

      final impulse = List<int>.filled(2000, 0)..[0] = 20000;
      final impulseWav = buildWav(sampleRate: 44100, data: encode16(impulse));
      final phasedWav = applyWavPhaser(impulseWav);
      expect(inspectWav(phasedWav).formatLabel, '16-bit PCM');
      final phased = decode16(phasedWav);
      expect(phased.length, 2000);
      expect(phased.any((sample) => sample != 0), isTrue);
      expect(phased.sublist(1).any((sample) => sample != 0), isTrue);
      expect(phased.every((sample) => sample.abs() <= 32767), isTrue);

      final fixed = applyWavPhaser(
        impulseWav,
        rateHz: 0.5,
        depth: 0,
        mix: 1,
        feedback: 0,
      );
      final swept = applyWavPhaser(
        impulseWav,
        rateHz: 2,
        depth: 1,
        mix: 1,
        feedback: 0,
      );
      expect(decode16(fixed), isNot(equals(decode16(swept))));

      final stereoData = <int>[];
      for (var frame = 0; frame < 500; frame++) {
        final left = frame == 0 ? 20000 : 0;
        stereoData.addAll([left & 0xFF, (left >> 8) & 0xFF, 0, 0]);
      }
      final stereoWet = applyWavPhaser(
        buildWav(sampleRate: 44100, channels: 2, data: stereoData),
      );
      final stereoView = ByteData.sublistView(
        Uint8List.fromList(stereoWet.sublist(44)),
      );
      var leftNonZero = false;
      for (var frame = 0; frame < 500; frame++) {
        final offset = frame * 4;
        expect(stereoView.getInt16(offset + 2, Endian.little), 0);
        if (stereoView.getInt16(offset, Endian.little) != 0) {
          leftNonZero = true;
        }
      }
      expect(leftNonZero, isTrue);

      List<int> encodeFloat32(List<double> samples) {
        final data = ByteData(samples.length * 4);
        for (var i = 0; i < samples.length; i++) {
          data.setFloat32(i * 4, samples[i], Endian.little);
        }
        return data.buffer.asUint8List();
      }

      final floatImpulse = List<double>.filled(300, 0)..[0] = 0.8;
      final floatWav = buildWav(
        sampleRate: 8000,
        bits: 32,
        formatTag: 3,
        data: encodeFloat32(floatImpulse),
      );
      final floatWet = applyWavPhaser(floatWav);
      expect(inspectWav(floatWet).formatName, 'IEEE Float');
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatWet.sublist(44)),
      );
      var floatTail = false;
      for (var frame = 0; frame < 300; frame++) {
        final value = floatView.getFloat32(frame * 4, Endian.little);
        expect(value.isFinite, isTrue);
        if (frame > 0 && value.abs() > 1e-6) floatTail = true;
      }
      expect(floatTail, isTrue);

      expect(() => applyWavPhaser(silence, rateHz: 0.01), throwsArgumentError);
      expect(() => applyWavPhaser(silence, rateHz: 10.1), throwsArgumentError);
      expect(
        () => applyWavPhaser(silence, rateHz: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavPhaser(silence, depth: -0.1), throwsArgumentError);
      expect(() => applyWavPhaser(silence, depth: 1.1), throwsArgumentError);
      expect(
        () => applyWavPhaser(silence, depth: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavPhaser(silence, mix: -0.1), throwsArgumentError);
      expect(() => applyWavPhaser(silence, mix: 1.1), throwsArgumentError);
      expect(
        () => applyWavPhaser(silence, mix: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavPhaser(silence, feedback: -0.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavPhaser(silence, feedback: 0.95),
        throwsArgumentError,
      );
      expect(
        () => applyWavPhaser(silence, feedback: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavPhaser(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavPhaser(buildWav(formatTag: 2, data: const [1, 2, 3, 4])),
        throwsFormatException,
      );
      expect(
        () => applyWavPhaser(buildWav(bits: 64, data: List<int>.filled(8, 0))),
        throwsArgumentError,
      );
      expect(
        () => applyWavPhaser(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('applies modulated delay-line vibrato to WAV audio', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final gainWav = buildWav(
        sampleRate: 44100,
        data: encode16(List<int>.filled(1000, 0)),
      );
      final dryCopy = applyWavVibrato(gainWav, mix: 0);
      expect(dryCopy, orderedEquals(gainWav));
      expect(identical(dryCopy, gainWav), isFalse);
      final zeroDepth = applyWavVibrato(gainWav, depthMs: 0);
      expect(zeroDepth, orderedEquals(gainWav));
      final silentOutput = decode16(applyWavVibrato(gainWav));
      expect(silentOutput.every((sample) => sample == 0), isTrue);

      final impulse = List<int>.filled(2000, 0)..[0] = 20000;
      final impulseWav = buildWav(sampleRate: 44100, data: encode16(impulse));
      final vibratoWav = applyWavVibrato(impulseWav, mix: 1);
      expect(inspectWav(vibratoWav).formatLabel, '16-bit PCM');
      final vibrato = decode16(vibratoWav);
      expect(vibrato.length, 2000);
      expect(vibrato[0], 0);
      expect(vibrato.sublist(1).any((sample) => sample != 0), isTrue);
      final shallow = decode16(applyWavVibrato(impulseWav, depthMs: 5, mix: 1));
      final deep = decode16(applyWavVibrato(impulseWav, depthMs: 10, mix: 1));
      expect(shallow, isNot(equals(deep)));

      final stereoData = <int>[];
      for (var frame = 0; frame < 500; frame++) {
        final left = frame == 0 ? 20000 : 0;
        stereoData.addAll([left & 0xFF, (left >> 8) & 0xFF, 0, 0]);
      }
      final stereoWet = applyWavVibrato(
        buildWav(sampleRate: 44100, channels: 2, data: stereoData),
      );
      final stereoView = ByteData.sublistView(
        Uint8List.fromList(stereoWet.sublist(44)),
      );
      var leftNonZero = false;
      for (var frame = 0; frame < 500; frame++) {
        final offset = frame * 4;
        expect(stereoView.getInt16(offset + 2, Endian.little), 0);
        if (stereoView.getInt16(offset, Endian.little) != 0) {
          leftNonZero = true;
        }
      }
      expect(leftNonZero, isTrue);

      List<int> encodeFloat32(List<double> samples) {
        final data = ByteData(samples.length * 4);
        for (var i = 0; i < samples.length; i++) {
          data.setFloat32(i * 4, samples[i], Endian.little);
        }
        return data.buffer.asUint8List();
      }

      final floatImpulse = List<double>.filled(300, 0)..[0] = 0.8;
      final floatWav = buildWav(
        sampleRate: 8000,
        bits: 32,
        formatTag: 3,
        data: encodeFloat32(floatImpulse),
      );
      final floatWet = applyWavVibrato(floatWav);
      expect(inspectWav(floatWet).formatName, 'IEEE Float');
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatWet.sublist(44)),
      );
      var floatTail = false;
      for (var frame = 0; frame < 300; frame++) {
        final value = floatView.getFloat32(frame * 4, Endian.little);
        expect(value.isFinite, isTrue);
        if (frame > 0 && value.abs() > 1e-6) floatTail = true;
      }
      expect(floatTail, isTrue);

      expect(() => applyWavVibrato(gainWav, rateHz: 0.05), throwsArgumentError);
      expect(() => applyWavVibrato(gainWav, rateHz: 12.1), throwsArgumentError);
      expect(
        () => applyWavVibrato(gainWav, rateHz: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavVibrato(gainWav, depthMs: -0.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavVibrato(gainWav, depthMs: 20.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavVibrato(gainWav, depthMs: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavVibrato(gainWav, mix: -0.1), throwsArgumentError);
      expect(() => applyWavVibrato(gainWav, mix: 1.1), throwsArgumentError);
      expect(
        () => applyWavVibrato(gainWav, mix: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavVibrato(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavVibrato(buildWav(formatTag: 2, data: const [1, 2, 3, 4])),
        throwsFormatException,
      );
      expect(
        () => applyWavVibrato(buildWav(bits: 64, data: List<int>.filled(8, 0))),
        throwsArgumentError,
      );
      expect(
        () => applyWavVibrato(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('auto pans stereo WAV audio with an equal-power LFO', () {
      List<int> encodeStereo(List<List<int>> frames) => [
        for (final frame in frames) ...[
          frame[0] & 0xFF,
          (frame[0] >> 8) & 0xFF,
          frame[1] & 0xFF,
          (frame[1] >> 8) & 0xFF,
        ],
      ];
      int sampleAt(Uint8List wav, int frame, int channel) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return view.getInt16(frame * 4 + channel * 2, Endian.little);
      }

      final frames = List<List<int>>.generate(1000, (_) => [20000, 20000]);
      final stereoWav = buildWav(
        sampleRate: 1000,
        channels: 2,
        data: encodeStereo(frames),
      );
      final dryCopy = applyWavAutoPan(stereoWav, mix: 0);
      expect(dryCopy, orderedEquals(stereoWav));
      expect(identical(dryCopy, stereoWav), isFalse);
      final zeroDepth = applyWavAutoPan(stereoWav, depth: 0);
      expect(zeroDepth, orderedEquals(stereoWav));

      final pannedWav = applyWavAutoPan(stereoWav, rateHz: 1, depth: 1, mix: 1);
      expect(inspectWav(pannedWav).formatLabel, '16-bit PCM');
      expect(sampleAt(pannedWav, 0, 0), closeTo(14142, 5));
      expect(sampleAt(pannedWav, 0, 1), closeTo(14142, 5));
      expect(sampleAt(pannedWav, 250, 0), closeTo(0, 1));
      expect(sampleAt(pannedWav, 250, 1), closeTo(20000, 5));
      expect(sampleAt(pannedWav, 500, 0), closeTo(14142, 5));
      expect(sampleAt(pannedWav, 500, 1), closeTo(14142, 5));
      expect(sampleAt(pannedWav, 750, 0), closeTo(20000, 5));
      expect(sampleAt(pannedWav, 750, 1), closeTo(0, 1));

      List<int> encodeFloatStereo(List<List<double>> floatFrames) {
        final data = ByteData(floatFrames.length * 8);
        for (var i = 0; i < floatFrames.length; i++) {
          data.setFloat32(i * 8, floatFrames[i][0], Endian.little);
          data.setFloat32(i * 8 + 4, floatFrames[i][1], Endian.little);
        }
        return data.buffer.asUint8List();
      }

      final floatWav = buildWav(
        sampleRate: 1000,
        channels: 2,
        bits: 32,
        formatTag: 3,
        data: encodeFloatStereo(
          List<List<double>>.generate(1000, (_) => [0.8, 0.8]),
        ),
      );
      final floatPanned = applyWavAutoPan(
        floatWav,
        rateHz: 1,
        depth: 1,
        mix: 1,
      );
      expect(inspectWav(floatPanned).formatName, 'IEEE Float');
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatPanned.sublist(44)),
      );
      expect(floatView.getFloat32(0, Endian.little), closeTo(0.565685, 1e-3));
      expect(floatView.getFloat32(4, Endian.little), closeTo(0.565685, 1e-3));
      expect(floatView.getFloat32(250 * 8, Endian.little), closeTo(0, 1e-4));
      expect(
        floatView.getFloat32(250 * 8 + 4, Endian.little),
        closeTo(0.8, 1e-3),
      );
      expect(floatView.getFloat32(750 * 8, Endian.little), closeTo(0.8, 1e-3));
      expect(
        floatView.getFloat32(750 * 8 + 4, Endian.little),
        closeTo(0, 1e-4),
      );

      expect(
        () => applyWavAutoPan(
          buildWav(sampleRate: 1000, data: const [0, 0, 0, 0]),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavAutoPan(buildWav(channels: 2, data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavAutoPan(
          buildWav(channels: 2, formatTag: 2, data: const [1, 2, 3, 4]),
        ),
        throwsFormatException,
      );
      expect(
        () => applyWavAutoPan(
          buildWav(channels: 2, bits: 64, data: List<int>.filled(16, 0)),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavAutoPan(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => applyWavAutoPan(stereoWav, rateHz: 0.01),
        throwsArgumentError,
      );
      expect(
        () => applyWavAutoPan(stereoWav, rateHz: 10.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavAutoPan(stereoWav, rateHz: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavAutoPan(stereoWav, depth: -0.1),
        throwsArgumentError,
      );
      expect(() => applyWavAutoPan(stereoWav, depth: 1.1), throwsArgumentError);
      expect(
        () => applyWavAutoPan(stereoWav, depth: double.nan),
        throwsArgumentError,
      );
      expect(() => applyWavAutoPan(stereoWav, mix: -0.1), throwsArgumentError);
      expect(() => applyWavAutoPan(stereoWav, mix: 1.1), throwsArgumentError);
      expect(
        () => applyWavAutoPan(stereoWav, mix: double.nan),
        throwsArgumentError,
      );
    });
    test('applies three-band equalizer gain to WAV audio', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final dcWav = buildWav(
        sampleRate: 8000,
        data: encode16(List<int>.filled(800, 1000)),
      );
      final zeroCopy = applyWavEq(dcWav);
      expect(zeroCopy, orderedEquals(dcWav));
      expect(identical(zeroCopy, dcWav), isFalse);
      final lowBoost = decode16(applyWavEq(dcWav, lowDb: 6));
      expect(lowBoost.last, closeTo(1995, 5));
      final lowCut = decode16(applyWavEq(dcWav, lowDb: -24));
      expect(lowCut.last, closeTo(63, 5));

      final sineSamples = [
        for (var i = 0; i < 1600; i++)
          (1500 * math.sin(2 * math.pi * 1000 * i / 8000)).round(),
      ];
      final sineWav = buildWav(sampleRate: 8000, data: encode16(sineSamples));
      double energy(List<int> samples) =>
          samples.fold(0.0, (sum, value) => sum + value * value);
      final baseEnergy = energy(decode16(sineWav));
      final midBoost = decode16(applyWavEq(sineWav, midDb: 12));
      expect(energy(midBoost), greaterThan(baseEnergy * 2));

      final alternating = [
        for (var i = 0; i < 800; i++) i.isEven ? 1000 : -1000,
      ];
      final alternatingWav = buildWav(
        sampleRate: 8000,
        data: encode16(alternating),
      );
      final alternatingBase = decode16(alternatingWav);
      final highBoost = decode16(applyWavEq(alternatingWav, highDb: 12));
      expect(energy(highBoost), greaterThan(energy(alternatingBase)));
      expect(highBoost, isNot(equals(alternatingBase)));

      final stereoData = <int>[];
      for (var frame = 0; frame < 400; frame++) {
        stereoData.addAll([1000 & 0xFF, (1000 >> 8) & 0xFF, 0, 0]);
      }
      final stereoBoost = applyWavEq(
        buildWav(sampleRate: 8000, channels: 2, data: stereoData),
        lowDb: 6,
      );
      final stereoView = ByteData.sublistView(
        Uint8List.fromList(stereoBoost.sublist(44)),
      );
      var leftNonZero = false;
      for (var frame = 0; frame < 400; frame++) {
        final offset = frame * 4;
        expect(stereoView.getInt16(offset + 2, Endian.little), 0);
        if (stereoView.getInt16(offset, Endian.little) != 0) {
          leftNonZero = true;
        }
      }
      expect(leftNonZero, isTrue);

      final floatData = ByteData(400 * 4);
      for (var i = 0; i < 400; i++) {
        floatData.setFloat32(i * 4, 0.1, Endian.little);
      }
      final floatWav = buildWav(
        sampleRate: 8000,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatBoost = applyWavEq(floatWav, lowDb: 6);
      expect(inspectWav(floatBoost).formatName, 'IEEE Float');
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatBoost.sublist(44)),
      );
      expect(
        floatView.getFloat32(399 * 4, Endian.little),
        closeTo(0.1 * math.pow(10, 6 / 20), 1e-3),
      );

      for (final gain in [-24.1, 24.1, double.nan]) {
        expect(() => applyWavEq(dcWav, lowDb: gain), throwsArgumentError);
        expect(() => applyWavEq(dcWav, midDb: gain), throwsArgumentError);
        expect(() => applyWavEq(dcWav, highDb: gain), throwsArgumentError);
      }
      expect(() => applyWavEq(buildWav(data: const [])), throwsArgumentError);
      expect(
        () => applyWavEq(buildWav(formatTag: 2, data: const [1, 2, 3, 4])),
        throwsFormatException,
      );
      expect(
        () => applyWavEq(buildWav(bits: 64, data: List<int>.filled(8, 0))),
        throwsArgumentError,
      );
      expect(
        () => applyWavEq(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('applies stereo ping-pong delay with bouncing echoes', () {
      List<int> encodeStereo(List<List<int>> frames) => [
        for (final frame in frames) ...[
          frame[0] & 0xFF,
          (frame[0] >> 8) & 0xFF,
          frame[1] & 0xFF,
          (frame[1] >> 8) & 0xFF,
        ],
      ];
      int sampleAt(Uint8List wav, int frame, int channel) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return view.getInt16(frame * 4 + channel * 2, Endian.little);
      }

      final frames = List<List<int>>.generate(
        100,
        (index) => index == 0 ? [10000, 10000] : [0, 0],
      );
      final stereoWav = buildWav(
        sampleRate: 1000,
        channels: 2,
        data: encodeStereo(frames),
      );
      final dryCopy = applyWavPingPongDelay(stereoWav, mix: 0);
      expect(dryCopy, orderedEquals(stereoWav));
      expect(identical(dryCopy, stereoWav), isFalse);

      final delayedWav = applyWavPingPongDelay(
        stereoWav,
        delayMs: 10,
        feedback: 0.5,
        mix: 1,
      );
      expect(inspectWav(delayedWav).formatLabel, '16-bit PCM');
      expect(sampleAt(delayedWav, 0, 0), closeTo(10000, 3));
      expect(sampleAt(delayedWav, 0, 1), closeTo(10000, 3));
      expect(sampleAt(delayedWav, 10, 0), closeTo(10000, 5));
      expect(sampleAt(delayedWav, 10, 1), closeTo(0, 1));
      expect(sampleAt(delayedWav, 20, 0), closeTo(0, 1));
      expect(sampleAt(delayedWav, 20, 1), closeTo(5000, 5));
      expect(sampleAt(delayedWav, 30, 0), closeTo(2500, 5));
      expect(sampleAt(delayedWav, 30, 1), closeTo(0, 1));
      expect(sampleAt(delayedWav, 40, 0), closeTo(0, 1));
      expect(sampleAt(delayedWav, 40, 1), closeTo(1250, 5));

      final floatData = ByteData(60 * 8);
      floatData.setFloat32(0, 0.5, Endian.little);
      floatData.setFloat32(4, 0.5, Endian.little);
      final floatWav = buildWav(
        sampleRate: 1000,
        channels: 2,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatDelayed = applyWavPingPongDelay(
        floatWav,
        delayMs: 10,
        feedback: 0.5,
        mix: 1,
      );
      expect(inspectWav(floatDelayed).formatName, 'IEEE Float');
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatDelayed.sublist(44)),
      );
      expect(floatView.getFloat32(0, Endian.little), closeTo(0.5, 1e-4));
      expect(floatView.getFloat32(10 * 8, Endian.little), closeTo(0.5, 1e-4));
      expect(floatView.getFloat32(10 * 8 + 4, Endian.little), closeTo(0, 1e-4));
      expect(floatView.getFloat32(20 * 8, Endian.little), closeTo(0, 1e-4));
      expect(
        floatView.getFloat32(20 * 8 + 4, Endian.little),
        closeTo(0.25, 1e-4),
      );

      expect(
        () => applyWavPingPongDelay(
          buildWav(sampleRate: 1000, data: const [0, 0, 0, 0]),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavPingPongDelay(buildWav(channels: 2, data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavPingPongDelay(
          buildWav(channels: 2, formatTag: 2, data: const [1, 2, 3, 4]),
        ),
        throwsFormatException,
      );
      expect(
        () => applyWavPingPongDelay(
          buildWav(channels: 2, bits: 64, data: List<int>.filled(16, 0)),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavPingPongDelay(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => applyWavPingPongDelay(stereoWav, delayMs: 0.5),
        throwsArgumentError,
      );
      expect(
        () => applyWavPingPongDelay(stereoWav, delayMs: 2000.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavPingPongDelay(stereoWav, delayMs: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavPingPongDelay(stereoWav, feedback: -0.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavPingPongDelay(stereoWav, feedback: 0.95),
        throwsArgumentError,
      );
      expect(
        () => applyWavPingPongDelay(stereoWav, feedback: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavPingPongDelay(stereoWav, mix: -0.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavPingPongDelay(stereoWav, mix: 1.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavPingPongDelay(stereoWav, mix: double.nan),
        throwsArgumentError,
      );
    });
    test('inverts mono and stereo WAV channel polarity', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final stereo = buildWav(
        sampleRate: 1000,
        channels: 2,
        data: encode16(const [1000, -2000, 3000, -4000]),
      );
      final leftOnly = applyWavPhaseInvert(
        stereo,
        invertLeft: true,
        invertRight: false,
      );
      expect(decode16(leftOnly), [-1000, -2000, -3000, -4000]);
      final rightOnly = applyWavPhaseInvert(
        stereo,
        invertLeft: false,
        invertRight: true,
      );
      expect(decode16(rightOnly), [1000, 2000, 3000, 4000]);
      final both = applyWavPhaseInvert(stereo);
      expect(decode16(both), [-1000, 2000, -3000, 4000]);
      expect(inspectWav(both).formatLabel, '16-bit PCM');

      final mono = buildWav(
        sampleRate: 1000,
        channels: 1,
        data: encode16(const [1500, -2500]),
      );
      expect(decode16(applyWavPhaseInvert(mono)), [-1500, 2500]);
      expect(
        decode16(
          applyWavPhaseInvert(mono, invertLeft: false, invertRight: true),
        ),
        [-1500, 2500],
      );

      final floatData = ByteData(8);
      floatData.setFloat32(0, 0.5, Endian.little);
      floatData.setFloat32(4, -0.25, Endian.little);
      final floatWav = buildWav(
        sampleRate: 1000,
        channels: 2,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatOut = applyWavPhaseInvert(floatWav);
      expect(inspectWav(floatOut).formatName, 'IEEE Float');
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatOut.sublist(44)),
      );
      expect(floatView.getFloat32(0, Endian.little), closeTo(-0.5, 1e-4));
      expect(floatView.getFloat32(4, Endian.little), closeTo(0.25, 1e-4));

      expect(
        () =>
            applyWavPhaseInvert(stereo, invertLeft: false, invertRight: false),
        throwsArgumentError,
      );
      expect(
        () => applyWavPhaseInvert(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavPhaseInvert(
          buildWav(formatTag: 2, data: const [1, 2, 3, 4]),
        ),
        throwsFormatException,
      );
      expect(
        () => applyWavPhaseInvert(
          buildWav(bits: 64, data: List<int>.filled(16, 0)),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavPhaseInvert(
          buildWav(channels: 3, data: encode16(const [1, 2, 3, 4, 5, 6])),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavPhaseInvert(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('applies static stereo balance to WAV channels', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      final stereo = buildWav(
        sampleRate: 1000,
        channels: 2,
        data: encode16(const [1000, 2000, -3000, -4000]),
      );
      final dry = applyWavBalance(stereo);
      expect(dry, orderedEquals(stereo));
      expect(identical(dry, stereo), isFalse);
      expect(decode16(applyWavBalance(stereo, balance: -1)), [
        1000,
        0,
        -3000,
        0,
      ]);
      expect(decode16(applyWavBalance(stereo, balance: 1)), [
        0,
        2000,
        0,
        -4000,
      ]);
      expect(decode16(applyWavBalance(stereo, balance: 0.5)), [
        500,
        2000,
        -1500,
        -4000,
      ]);
      expect(decode16(applyWavBalance(stereo, balance: -0.5)), [
        1000,
        1000,
        -3000,
        -2000,
      ]);
      expect(
        inspectWav(applyWavBalance(stereo, balance: 0.5)).formatLabel,
        '16-bit PCM',
      );

      final floatData = ByteData(8);
      floatData.setFloat32(0, 0.5, Endian.little);
      floatData.setFloat32(4, -0.25, Endian.little);
      final floatWav = buildWav(
        sampleRate: 1000,
        channels: 2,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatOut = applyWavBalance(floatWav, balance: 0.5);
      expect(inspectWav(floatOut).formatName, 'IEEE Float');
      final floatView = ByteData.sublistView(
        Uint8List.fromList(floatOut.sublist(44)),
      );
      expect(floatView.getFloat32(0, Endian.little), closeTo(0.25, 1e-4));
      expect(floatView.getFloat32(4, Endian.little), closeTo(-0.25, 1e-4));

      expect(() => applyWavBalance(stereo, balance: -1.1), throwsArgumentError);
      expect(() => applyWavBalance(stereo, balance: 1.1), throwsArgumentError);
      expect(
        () => applyWavBalance(stereo, balance: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavBalance(
          buildWav(sampleRate: 1000, channels: 1, data: encode16(const [1000])),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavBalance(buildWav(channels: 2, data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavBalance(
          buildWav(channels: 2, formatTag: 2, data: const [1, 2, 3, 4]),
        ),
        throwsFormatException,
      );
      expect(
        () => applyWavBalance(
          buildWav(channels: 2, bits: 64, data: List<int>.filled(16, 0)),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavBalance(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('generates linear and logarithmic frequency sweeps', () {
      final tone = generateToneWav(
        frequency: 100,
        durationSeconds: 0.01,
        sampleRate: 10000,
      );
      expect(
        generateSweepWav(
          startFrequency: 100,
          endFrequency: 100,
          durationSeconds: 0.01,
          sampleRate: 10000,
          logarithmic: false,
        ),
        orderedEquals(tone),
      );
      expect(
        generateSweepWav(
          startFrequency: 100,
          endFrequency: 100,
          durationSeconds: 0.01,
          sampleRate: 10000,
          logarithmic: true,
        ),
        orderedEquals(tone),
      );

      final linear = generateSweepWav(
        startFrequency: 100,
        endFrequency: 200,
        durationSeconds: 0.1,
        sampleRate: 10000,
        channels: 1,
        bitsPerSample: 16,
        amplitude: 0.5,
        logarithmic: false,
      );
      final linearInfo = inspectWav(linear);
      expect(linearInfo.formatLabel, '16-bit PCM');
      expect(linearInfo.sampleRate, 10000);
      expect(linearInfo.frameCount, 1000);
      expect(linear.length, 44 + 2000);
      final linearView = ByteData.sublistView(
        Uint8List.fromList(linear.sublist(44)),
      );
      expect(linearView.getInt16(0, Endian.little), 0);
      expect(linearView.getInt16(500 * 2, Endian.little), closeTo(16384, 2));

      final logSweep = generateSweepWav(
        startFrequency: 100,
        endFrequency: 200,
        durationSeconds: 0.1,
        sampleRate: 10000,
        amplitude: 0.5,
        logarithmic: true,
      );
      final logView = ByteData.sublistView(
        Uint8List.fromList(logSweep.sublist(44)),
      );
      final cycles = 100 * 0.1 / math.log(2) * (math.pow(2, 0.5) - 1);
      final expected = (0.5 * math.sin(2 * math.pi * cycles) * 32767).round();
      expect(logView.getInt16(500 * 2, Endian.little), closeTo(expected, 2));
      expect(logSweep, isNot(orderedEquals(linear)));

      for (final bits in [8, 16, 24, 32]) {
        final wav = generateSweepWav(
          startFrequency: 100,
          endFrequency: 400,
          durationSeconds: 0.02,
          sampleRate: 8000,
          channels: 2,
          bitsPerSample: bits,
          amplitude: 0.4,
        );
        final info = inspectWav(wav);
        expect(info.sampleRate, 8000);
        expect(info.channels, 2);
        expect(info.bitsPerSample, bits);
        expect(info.frameCount, 160);
      }
      final downSweep = generateSweepWav(
        startFrequency: 400,
        endFrequency: 100,
        durationSeconds: 0.02,
        sampleRate: 8000,
        logarithmic: true,
      );
      expect(inspectWav(downSweep).frameCount, 160);

      expect(() => generateSweepWav(startFrequency: 0), throwsArgumentError);
      expect(
        () => generateSweepWav(startFrequency: double.nan),
        throwsArgumentError,
      );
      expect(() => generateSweepWav(endFrequency: -5), throwsArgumentError);
      expect(
        () => generateSweepWav(endFrequency: double.infinity),
        throwsArgumentError,
      );
      expect(
        () => generateSweepWav(startFrequency: 500, sampleRate: 1000),
        throwsArgumentError,
      );
      expect(
        () => generateSweepWav(endFrequency: 500, sampleRate: 1000),
        throwsArgumentError,
      );
      expect(() => generateSweepWav(sampleRate: 0), throwsArgumentError);
      expect(() => generateSweepWav(sampleRate: 1000001), throwsArgumentError);
      expect(() => generateSweepWav(durationSeconds: 0), throwsArgumentError);
      expect(() => generateSweepWav(durationSeconds: 301), throwsArgumentError);
      expect(
        () => generateSweepWav(durationSeconds: double.nan),
        throwsArgumentError,
      );
      expect(() => generateSweepWav(channels: 3), throwsArgumentError);
      expect(() => generateSweepWav(bitsPerSample: 12), throwsArgumentError);
      expect(() => generateSweepWav(amplitude: -0.1), throwsArgumentError);
      expect(() => generateSweepWav(amplitude: 1.1), throwsArgumentError);
      expect(
        () => generateSweepWav(amplitude: double.nan),
        throwsArgumentError,
      );
      expect(
        () => generateSweepWav(
          startFrequency: 0.1,
          endFrequency: 0.2,
          durationSeconds: 0.0001,
          sampleRate: 1,
        ),
        throwsArgumentError,
      );
    });
    test('applies reverse reverb with reverberated pre-echo', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];
      List<int> decode16(Uint8List wav) {
        final view = ByteData.sublistView(Uint8List.fromList(wav.sublist(44)));
        return [
          for (var offset = 0; offset + 1 < view.lengthInBytes; offset += 2)
            view.getInt16(offset, Endian.little),
        ];
      }

      const frameCount = 3000;
      final samples = List<int>.filled(frameCount * 2, 0);
      samples[2500 * 2] = 20000;
      samples[2500 * 2 + 1] = 20000;
      final stereo = buildWav(
        sampleRate: 44100,
        channels: 2,
        data: encode16(samples),
      );
      final originalSamples = decode16(stereo);
      final dry = applyWavReverseReverb(stereo, mix: 0);
      expect(decode16(dry), orderedEquals(originalSamples));

      final wet = applyWavReverseReverb(
        stereo,
        roomSize: 0.85,
        damping: 0.2,
        mix: 1,
      );
      expect(inspectWav(wet).formatLabel, '16-bit PCM');
      final wetSamples = decode16(wet);
      var preEnergy = 0;
      for (var frame = 0; frame < 2500; frame++) {
        preEnergy +=
            wetSamples[frame * 2].abs() + wetSamples[frame * 2 + 1].abs();
      }
      expect(preEnergy, greaterThan(0));

      final forward = applyWavReverb(
        stereo,
        roomSize: 0.85,
        damping: 0.2,
        mix: 1,
      );
      final forwardSamples = decode16(forward);
      var forwardPreEnergy = 0;
      for (var frame = 0; frame < 2500; frame++) {
        forwardPreEnergy +=
            forwardSamples[frame * 2].abs() +
            forwardSamples[frame * 2 + 1].abs();
      }
      expect(forwardPreEnergy, 0);

      final floatData = ByteData(20 * 2 * 4);
      floatData.setFloat32(0, 0.8, Endian.little);
      floatData.setFloat32(4, 0.8, Endian.little);
      final floatWav = buildWav(
        sampleRate: 44100,
        channels: 2,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatOut = applyWavReverseReverb(floatWav, mix: 0.3);
      expect(inspectWav(floatOut).formatName, 'IEEE Float');

      expect(
        () => applyWavReverseReverb(stereo, roomSize: -0.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavReverseReverb(stereo, roomSize: 0.96),
        throwsArgumentError,
      );
      expect(
        () => applyWavReverseReverb(stereo, damping: -0.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavReverseReverb(stereo, damping: 1.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavReverseReverb(stereo, mix: -0.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavReverseReverb(stereo, mix: 1.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavReverseReverb(stereo, roomSize: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavReverseReverb(buildWav(channels: 2, data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavReverseReverb(
          buildWav(formatTag: 2, data: const [1, 2, 3, 4]),
        ),
        throwsFormatException,
      );
      expect(
        () => applyWavReverseReverb(
          buildWav(bits: 64, data: List<int>.filled(16, 0)),
        ),
        throwsArgumentError,
      );
      expect(
        () => applyWavReverseReverb(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        decode16(
          applyWavReverseReverb(dry, roomSize: 0.75, damping: 0.4, mix: 0),
        ),
        orderedEquals(originalSamples),
      );
    });
    test('analyzes WAV stereo correlation and mid/side energy', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];

      final identical = analyzeWavStereo(
        buildWav(
          sampleRate: 1000,
          channels: 2,
          data: encode16(const [1000, 1000, -2000, -2000]),
        ),
      );
      expect(identical.frameCount, 2);
      expect(identical.sampleRate, 1000);
      expect(identical.correlation, closeTo(1, 1e-9));
      expect(identical.sideRms, closeTo(0, 1e-9));
      expect(identical.midRms, closeTo(identical.leftRms, 1e-9));
      expect(identical.phaseLabel, 'In phase');
      expect(identical.stereoWidth, closeTo(0, 1e-9));

      final inverted = analyzeWavStereo(
        buildWav(
          sampleRate: 1000,
          channels: 2,
          data: encode16(const [1000, -1000, -2000, 2000]),
        ),
      );
      expect(inverted.correlation, closeTo(-1, 1e-9));
      expect(inverted.midRms, closeTo(0, 1e-9));
      expect(inverted.phaseLabel, 'Out of phase');

      final wide = analyzeWavStereo(
        buildWav(
          sampleRate: 1000,
          channels: 2,
          data: encode16(const [10000, 0, 0, 10000]),
        ),
      );
      expect(wide.correlation, closeTo(0, 1e-9));
      expect(wide.leftRms, closeTo(wide.rightRms, 1e-9));
      expect(wide.stereoWidth, closeTo(1, 1e-9));
      expect(wide.phaseLabel, 'Wide / uncorrelated');

      final silent = analyzeWavStereo(
        buildWav(
          sampleRate: 1000,
          channels: 2,
          data: encode16(const [0, 0, 0, 0]),
        ),
      );
      expect(silent.correlation, 0);
      expect(silent.leftRms, 0);
      expect(silent.rightRms, 0);
      expect(silent.stereoWidth, 0);
      expect(silent.phaseLabel, 'Silent');

      final floatData = ByteData(16);
      floatData.setFloat32(0, 0.5, Endian.little);
      floatData.setFloat32(4, 0.5, Endian.little);
      floatData.setFloat32(8, -0.25, Endian.little);
      floatData.setFloat32(12, -0.25, Endian.little);
      final floatWav = buildWav(
        sampleRate: 1000,
        channels: 2,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatStats = analyzeWavStereo(floatWav);
      expect(floatStats.correlation, closeTo(1, 1e-4));
      expect(floatStats.sideRms, closeTo(0, 1e-4));
      expect(floatStats.phaseLabel, 'In phase');

      expect(
        () => analyzeWavStereo(
          buildWav(sampleRate: 1000, channels: 1, data: encode16(const [1000])),
        ),
        throwsArgumentError,
      );
      expect(
        () => analyzeWavStereo(buildWav(channels: 2, data: const [])),
        throwsArgumentError,
      );
      expect(
        () => analyzeWavStereo(
          buildWav(channels: 2, formatTag: 2, data: const [1, 2, 3, 4]),
        ),
        throwsFormatException,
      );
      expect(
        () => analyzeWavStereo(
          buildWav(channels: 2, bits: 64, data: List<int>.filled(16, 0)),
        ),
        throwsArgumentError,
      );
      expect(
        () => analyzeWavStereo(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('dithers WAV audio during PCM bit depth conversion', () {
      List<int> encode16(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];

      final input = buildWav(
        sampleRate: 1000,
        channels: 2,
        data: encode16(const [
          0,
          10000,
          -10000,
          20000,
          5000,
          -5000,
          15000,
          -15000,
        ]),
      );
      final plain8 = convertWavBitDepth(
        input,
        audioFormat: 1,
        bitsPerSample: 8,
      );
      final noDither = applyWavDither(
        input,
        targetBits: 8,
        amount: 0,
        random: math.Random(42),
      );
      expect(noDither, orderedEquals(plain8));
      final dithered8 = applyWavDither(
        input,
        targetBits: 8,
        amount: 1.0,
        random: math.Random(42),
      );
      final ditheredRepeat = applyWavDither(
        input,
        targetBits: 8,
        amount: 1.0,
        random: math.Random(42),
      );
      expect(dithered8, orderedEquals(ditheredRepeat));
      expect(dithered8, isNot(orderedEquals(plain8)));
      final info8 = inspectWav(dithered8);
      expect(info8.audioFormat, 1);
      expect(info8.formatLabel, '8-bit PCM');
      expect(info8.channels, 2);
      expect(info8.sampleRate, 1000);
      expect(info8.frameCount, 4);
      expect(info8.dataSizeBytes, 8);

      for (final bits in [8, 16, 24, 32]) {
        final out = applyWavDither(
          input,
          targetBits: bits,
          amount: 0.5,
          random: math.Random(7),
        );
        final info = inspectWav(out);
        expect(info.bitsPerSample, bits);
        expect(info.formatLabel, '$bits-bit PCM');
        expect(info.frameCount, 4);
        expect(info.channels, 2);
        expect(info.dataSizeBytes, 4 * 2 * (bits ~/ 8));
      }

      final floatData = ByteData(2 * 2 * 4);
      floatData.setFloat32(0, 0.5, Endian.little);
      floatData.setFloat32(4, -0.5, Endian.little);
      floatData.setFloat32(8, 0.25, Endian.little);
      floatData.setFloat32(12, 0.75, Endian.little);
      final floatWav = buildWav(
        sampleRate: 1000,
        channels: 2,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final fromFloat = applyWavDither(
        floatWav,
        targetBits: 16,
        amount: 0,
        random: math.Random(1),
      );
      final fromFloatInfo = inspectWav(fromFloat);
      expect(fromFloatInfo.audioFormat, 1);
      expect(fromFloatInfo.bitsPerSample, 16);
      expect(fromFloatInfo.frameCount, 2);

      expect(() => applyWavDither(input, targetBits: 12), throwsArgumentError);
      expect(() => applyWavDither(input, targetBits: 64), throwsArgumentError);
      expect(() => applyWavDither(input, amount: -0.1), throwsArgumentError);
      expect(() => applyWavDither(input, amount: 2.1), throwsArgumentError);
      expect(
        () => applyWavDither(input, amount: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavDither(buildWav(channels: 2, data: const [])),
        throwsArgumentError,
      );
      expect(
        () => applyWavDither(buildWav(formatTag: 2, data: const [1, 2, 3, 4])),
        throwsFormatException,
      );
      expect(
        () => applyWavDither(buildWav(bits: 64, data: List<int>.filled(16, 0))),
        throwsArgumentError,
      );
      expect(
        () => applyWavDither(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('analyzes WAV spectrum frequency content', () {
      List<int> encode16Spectrum(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];

      const sampleRate = 8000;
      const frames = 8000;
      final sine = [
        for (var index = 0; index < frames; index++)
          (math.sin(2 * math.pi * 440 * index / sampleRate) * 16384).round(),
      ];
      final wav = buildWav(
        sampleRate: sampleRate,
        data: encode16Spectrum(sine),
      );
      final stats = analyzeWavSpectrum(wav);
      expect(stats.sampleRate, sampleRate);
      expect(stats.frameCount, frames);
      expect(stats.fftSize, 4096);
      expect(stats.dominantFrequencyHz, closeTo(440, 10));
      expect(stats.spectralCentroidHz, closeTo(440, 30));
      expect(stats.lowEnergyRatio, lessThan(0.05));
      expect(stats.midEnergyRatio, greaterThan(0.9));
      expect(stats.highEnergyRatio, lessThan(0.05));
      expect(stats.rms, closeTo(0.3535, 0.03));
      expect(stats.spectrum.length, 48);
      expect(stats.spectrum.every((value) => value >= 0 && value <= 1), isTrue);
      expect(stats.spectrum.reduce((a, b) => a > b ? a : b), closeTo(1, 0.001));

      final highSine = [
        for (var index = 0; index < 16000; index++)
          (math.sin(2 * math.pi * 5000 * index / 16000) * 12000).round(),
      ];
      final highStats = analyzeWavSpectrum(
        buildWav(sampleRate: 16000, data: encode16Spectrum(highSine)),
      );
      expect(highStats.dominantFrequencyHz, closeTo(5000, 30));
      expect(highStats.highEnergyRatio, greaterThan(0.8));

      final silent = analyzeWavSpectrum(
        buildWav(
          sampleRate: sampleRate,
          data: encode16Spectrum(List<int>.filled(256, 0)),
        ),
      );
      expect(silent.dominantFrequencyHz, 0);
      expect(silent.spectralCentroidHz, 0);
      expect(silent.lowEnergyRatio, 0);
      expect(silent.midEnergyRatio, 0);
      expect(silent.highEnergyRatio, 0);
      expect(silent.rms, 0);
      expect(silent.spectrum.every((value) => value == 0), isTrue);

      expect(
        () => analyzeWavSpectrum(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => analyzeWavSpectrum(
          buildWav(formatTag: 2, data: const [1, 2, 3, 4]),
        ),
        throwsFormatException,
      );
      expect(
        () => analyzeWavSpectrum(
          buildWav(bits: 64, data: List<int>.filled(16, 0)),
        ),
        throwsArgumentError,
      );
      expect(
        () => analyzeWavSpectrum(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => analyzeWavSpectrum(wav, maxFftSize: 1000),
        throwsArgumentError,
      );
    });
    test('inserts leading and trailing silence into WAV files', () {
      List<int> encode16Silence(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];

      final input = buildWav(
        sampleRate: 1000,
        data: encode16Silence(const [1000, 2000, 3000, 4000]),
      );
      final padded = insertWavSilence(
        input,
        leadingSeconds: 0.01,
        trailingSeconds: 0.02,
      );
      final info = inspectWav(padded);
      expect(info.sampleRate, 1000);
      expect(info.bitsPerSample, 16);
      expect(info.channels, 1);
      expect(info.frameCount, 34);
      expect(info.dataSizeBytes, 68);
      expect(padded.sublist(44, 64).every((byte) => byte == 0), isTrue);
      final view = ByteData.sublistView(padded);
      expect(view.getInt16(64, Endian.little), 1000);
      expect(view.getInt16(70, Endian.little), 4000);
      expect(padded.sublist(72).every((byte) => byte == 0), isTrue);
      final trimmed = trimWavSilence(padded, thresholdDb: -80);
      expect(inspectWav(trimmed).frameCount, 4);

      final input8 = buildWav(sampleRate: 1000, bits: 8, data: const [10, 20]);
      final padded8 = insertWavSilence(input8, leadingSeconds: 0.002);
      final info8 = inspectWav(padded8);
      expect(info8.frameCount, 4);
      expect(padded8.sublist(44, 46), orderedEquals([128, 128]));
      expect(padded8[46], 10);
      expect(padded8[47], 20);

      final floatData = ByteData(2 * 4);
      floatData.setFloat32(0, 0.5, Endian.little);
      floatData.setFloat32(4, -0.5, Endian.little);
      final floatWav = buildWav(
        sampleRate: 1000,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final paddedFloat = insertWavSilence(floatWav, trailingSeconds: 0.001);
      final floatInfo = inspectWav(paddedFloat);
      expect(floatInfo.audioFormat, 3);
      expect(floatInfo.frameCount, 3);
      expect(paddedFloat.sublist(52).every((byte) => byte == 0), isTrue);

      final stereo = buildWav(
        sampleRate: 1000,
        channels: 2,
        data: encode16Silence(const [1000, 2000, 3000, 4000]),
      );
      final paddedStereo = insertWavSilence(stereo, trailingSeconds: 0.002);
      final stereoInfo = inspectWav(paddedStereo);
      expect(stereoInfo.channels, 2);
      expect(stereoInfo.frameCount, 4);
      expect(stereoInfo.dataSizeBytes, 16);

      expect(
        () => insertWavSilence(input, leadingSeconds: -0.1),
        throwsArgumentError,
      );
      expect(
        () => insertWavSilence(input, trailingSeconds: 601),
        throwsArgumentError,
      );
      expect(
        () => insertWavSilence(input, leadingSeconds: double.nan),
        throwsArgumentError,
      );
      expect(() => insertWavSilence(input), throwsArgumentError);
      expect(
        () => insertWavSilence(input, leadingSeconds: 0.0001),
        throwsArgumentError,
      );
      expect(
        () => insertWavSilence(buildWav(data: const []), leadingSeconds: 1),
        throwsArgumentError,
      );
      expect(
        () => insertWavSilence(
          buildWav(formatTag: 2, data: const [1, 2, 3, 4]),
          leadingSeconds: 1,
        ),
        throwsFormatException,
      );
      expect(
        () => insertWavSilence(
          buildWav(bits: 64, data: List<int>.filled(16, 0)),
          leadingSeconds: 1,
        ),
        throwsArgumentError,
      );
      expect(
        () =>
            insertWavSilence(Uint8List.fromList([1, 2, 3]), leadingSeconds: 1),
        throwsFormatException,
      );
    });
    test('shapes WAV amplitude with an ADSR envelope', () {
      List<int> encode16Envelope(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];

      final input = buildWav(
        sampleRate: 1000,
        data: encode16Envelope(List<int>.filled(1000, 10000)),
      );
      final shaped = applyWavEnvelope(
        input,
        attackSeconds: 0.01,
        decaySeconds: 0.01,
        sustainLevel: 0.5,
        releaseSeconds: 0.01,
      );
      final info = inspectWav(shaped);
      expect(info.frameCount, 1000);
      expect(info.bitsPerSample, 16);
      expect(info.channels, 1);
      expect(info.dataSizeBytes, 2000);
      final view = ByteData.sublistView(shaped);
      int sampleAt(int frame) => view.getInt16(44 + frame * 2, Endian.little);
      expect(sampleAt(0), 0);
      expect(sampleAt(9), closeTo(10000, 2));
      expect(sampleAt(10), closeTo(9500, 3));
      expect(sampleAt(19), closeTo(5000, 3));
      expect(sampleAt(500), closeTo(5000, 3));
      expect(sampleAt(990), closeTo(5000, 3));
      expect(sampleAt(999), 0);

      final flat = applyWavEnvelope(
        input,
        attackSeconds: 0,
        decaySeconds: 0,
        sustainLevel: 0.5,
        releaseSeconds: 0,
      );
      final flatView = ByteData.sublistView(flat);
      expect(flatView.getInt16(44, Endian.little), closeTo(5000, 3));
      expect(flatView.getInt16(44 + 999 * 2, Endian.little), closeTo(5000, 3));

      final floatData = ByteData(4 * 4);
      for (var frame = 0; frame < 4; frame++) {
        floatData.setFloat32(frame * 4, 0.5, Endian.little);
      }
      final floatWav = buildWav(
        sampleRate: 1000,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final shapedFloat = applyWavEnvelope(
        floatWav,
        attackSeconds: 0,
        decaySeconds: 0,
        sustainLevel: 0.5,
        releaseSeconds: 0,
      );
      final floatInfo = inspectWav(shapedFloat);
      expect(floatInfo.audioFormat, 3);
      expect(floatInfo.frameCount, 4);
      final floatOutView = ByteData.sublistView(shapedFloat);
      expect(floatOutView.getFloat32(44, Endian.little), closeTo(0.25, 1e-5));

      expect(
        () => applyWavEnvelope(input, attackSeconds: -0.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavEnvelope(input, decaySeconds: 61),
        throwsArgumentError,
      );
      expect(
        () => applyWavEnvelope(input, releaseSeconds: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavEnvelope(input, sustainLevel: -0.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavEnvelope(input, sustainLevel: 1.1),
        throwsArgumentError,
      );
      expect(
        () => applyWavEnvelope(input, sustainLevel: double.nan),
        throwsArgumentError,
      );
      expect(
        () => applyWavEnvelope(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () =>
            applyWavEnvelope(buildWav(formatTag: 2, data: const [1, 2, 3, 4])),
        throwsFormatException,
      );
      expect(
        () =>
            applyWavEnvelope(buildWav(bits: 64, data: List<int>.filled(16, 0))),
        throwsArgumentError,
      );
      expect(
        () => applyWavEnvelope(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('analyzes WAV dynamics levels, crest factor, and clipping', () {
      List<int> encode16Dynamics(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];

      final constant = analyzeWavDynamics(
        buildWav(
          sampleRate: 1000,
          data: encode16Dynamics(List<int>.filled(100, 10000)),
        ),
      );
      expect(constant.frameCount, 100);
      expect(constant.sampleRate, 1000);
      expect(constant.channels, 1);
      expect(constant.bitsPerSample, 16);
      expect(constant.peakLinear, closeTo(10000 / 32768, 1e-4));
      expect(constant.rmsLinear, closeTo(10000 / 32768, 1e-4));
      expect(constant.peakDbfs, closeTo(-10.31, 0.05));
      expect(constant.rmsDbfs, closeTo(-10.31, 0.05));
      expect(constant.crestFactorDb, closeTo(0, 0.01));
      expect(constant.clippedSamples, 0);

      final sine = analyzeWavDynamics(
        buildWav(
          sampleRate: 1000,
          data: encode16Dynamics([
            for (var index = 0; index < 4000; index++)
              (math.sin(2 * math.pi * 10 * index / 1000) * 16384).round(),
          ]),
        ),
      );
      expect(sine.peakDbfs, closeTo(-6.02, 0.05));
      expect(sine.rmsDbfs, closeTo(-9.03, 0.05));
      expect(sine.crestFactorDb, closeTo(3.01, 0.05));
      expect(sine.clippedSamples, 0);

      final stereoData = ByteData(8 * 4);
      const stereoValues = [1.0, -0.5, 0.5, -1.0, 0.0, 0.0, 0.25, -0.25];
      for (var index = 0; index < stereoValues.length; index++) {
        stereoData.setFloat32(index * 4, stereoValues[index], Endian.little);
      }
      final stereo = analyzeWavDynamics(
        buildWav(
          sampleRate: 1000,
          channels: 2,
          bits: 32,
          formatTag: 3,
          data: stereoData.buffer.asUint8List(),
        ),
      );
      expect(stereo.frameCount, 4);
      expect(stereo.channels, 2);
      expect(stereo.peakLinear, 1.0);
      expect(stereo.peakDbfs, closeTo(0, 0.001));
      expect(stereo.rmsLinear, closeTo(0.57282, 1e-4));
      expect(stereo.rmsDbfs, closeTo(-4.84, 0.05));
      expect(stereo.crestFactorDb, closeTo(4.84, 0.05));
      expect(stereo.clippedSamples, 2);

      final silent = analyzeWavDynamics(
        buildWav(
          sampleRate: 1000,
          data: encode16Dynamics(List<int>.filled(64, 0)),
        ),
      );
      expect(silent.peakLinear, 0);
      expect(silent.rmsLinear, 0);
      expect(silent.peakDbfs, -120);
      expect(silent.rmsDbfs, -120);
      expect(silent.crestFactorDb, 0);
      expect(silent.clippedSamples, 0);

      expect(
        () => analyzeWavDynamics(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => analyzeWavDynamics(
          buildWav(formatTag: 2, data: const [1, 2, 3, 4]),
        ),
        throwsFormatException,
      );
      expect(
        () => analyzeWavDynamics(
          buildWav(bits: 64, data: List<int>.filled(16, 0)),
        ),
        throwsArgumentError,
      );
      expect(
        () => analyzeWavDynamics(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('finds silent regions in WAV audio', () {
      List<int> encode16Regions(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];

      final data = [
        ...List<int>.filled(500, 10000),
        ...List<int>.filled(300, 0),
        ...List<int>.filled(400, 10000),
        ...List<int>.filled(200, 0),
      ];
      final wav = buildWav(sampleRate: 1000, data: encode16Regions(data));
      final regions = findWavSilenceRegions(
        wav,
        thresholdDb: -50,
        minDurationSeconds: 0.2,
      );
      expect(regions.length, 2);
      expect(regions[0].startSeconds, closeTo(0.5, 1e-6));
      expect(regions[0].endSeconds, closeTo(0.8, 1e-6));
      expect(regions[0].durationSeconds, closeTo(0.3, 1e-6));
      expect(regions[1].startSeconds, closeTo(1.2, 1e-6));
      expect(regions[1].endSeconds, closeTo(1.4, 1e-6));
      expect(regions[1].durationSeconds, closeTo(0.2, 1e-6));

      final longer = findWavSilenceRegions(
        wav,
        thresholdDb: -50,
        minDurationSeconds: 0.25,
      );
      expect(longer.length, 1);
      expect(longer.first.startSeconds, closeTo(0.5, 1e-6));

      final leading = buildWav(
        sampleRate: 1000,
        data: encode16Regions([
          ...List<int>.filled(200, 0),
          ...List<int>.filled(300, 10000),
          ...List<int>.filled(100, 0),
        ]),
      );
      final leadingRegions = findWavSilenceRegions(
        leading,
        thresholdDb: -50,
        minDurationSeconds: 0,
      );
      expect(leadingRegions.length, 2);
      expect(leadingRegions[0].startSeconds, 0);
      expect(leadingRegions[0].endSeconds, closeTo(0.2, 1e-6));
      expect(leadingRegions[1].startSeconds, closeTo(0.5, 1e-6));
      expect(leadingRegions[1].endSeconds, closeTo(0.6, 1e-6));

      final eightBit = buildWav(
        sampleRate: 1000,
        bits: 8,
        data: [
          ...List<int>.filled(100, 128),
          ...List<int>.filled(200, 200),
          ...List<int>.filled(100, 128),
        ],
      );
      final bitRegions = findWavSilenceRegions(
        eightBit,
        thresholdDb: -50,
        minDurationSeconds: 0,
      );
      expect(bitRegions.length, 2);
      expect(bitRegions[0].startSeconds, 0);
      expect(bitRegions[0].endSeconds, closeTo(0.1, 1e-6));
      expect(bitRegions[1].startSeconds, closeTo(0.3, 1e-6));
      expect(bitRegions[1].endSeconds, closeTo(0.4, 1e-6));

      expect(
        () => findWavSilenceRegions(wav, thresholdDb: -121),
        throwsArgumentError,
      );
      expect(
        () => findWavSilenceRegions(wav, thresholdDb: 1),
        throwsArgumentError,
      );
      expect(
        () => findWavSilenceRegions(wav, thresholdDb: double.nan),
        throwsArgumentError,
      );
      expect(
        () => findWavSilenceRegions(wav, minDurationSeconds: -0.1),
        throwsArgumentError,
      );
      expect(
        () => findWavSilenceRegions(wav, minDurationSeconds: 601),
        throwsArgumentError,
      );
      expect(
        () => findWavSilenceRegions(wav, minDurationSeconds: double.nan),
        throwsArgumentError,
      );
      expect(
        () => findWavSilenceRegions(buildWav(data: const [])),
        throwsArgumentError,
      );
      expect(
        () => findWavSilenceRegions(
          buildWav(formatTag: 2, data: const [1, 2, 3, 4]),
        ),
        throwsFormatException,
      );
      expect(
        () => findWavSilenceRegions(
          buildWav(bits: 64, data: List<int>.filled(16, 0)),
        ),
        throwsArgumentError,
      );
      expect(
        () => findWavSilenceRegions(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
    test('crossfades two WAV files with linear and equal-power curves', () {
      List<int> encode16Crossfade(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];

      final first = buildWav(
        sampleRate: 1000,
        data: encode16Crossfade(List<int>.filled(100, 10000)),
      );
      final second = buildWav(
        sampleRate: 1000,
        data: encode16Crossfade(List<int>.filled(100, 20000)),
      );
      final linear = crossfadeWavs(
        first,
        second,
        crossfadeSeconds: 0.01,
        equalPower: false,
      );
      final linearInfo = inspectWav(linear);
      expect(linearInfo.frameCount, 190);
      expect(linearInfo.dataSizeBytes, 380);
      final linearView = ByteData.sublistView(linear);
      int linearSample(int frame) =>
          linearView.getInt16(44 + frame * 2, Endian.little);
      expect(linearSample(0), 10000);
      expect(linearSample(89), 10000);
      expect(linearSample(90), 10000);
      expect(linearSample(91), closeTo(11111, 5));
      expect(linearSample(99), closeTo(20000, 2));
      expect(linearSample(100), 20000);
      expect(linearSample(189), 20000);

      final equal = crossfadeWavs(
        first,
        second,
        crossfadeSeconds: 0.011,
        equalPower: true,
      );
      final equalInfo = inspectWav(equal);
      expect(equalInfo.frameCount, 189);
      final equalView = ByteData.sublistView(equal);
      final midSample = equalView.getInt16(44 + (89 + 5) * 2, Endian.little);
      expect(midSample, closeTo(21213, 15));
      expect(midSample, greaterThan(18000));

      final shortFirst = buildWav(
        sampleRate: 1000,
        data: encode16Crossfade(const [10000, 10000, 10000, 10000]),
      );
      final shortSecond = buildWav(
        sampleRate: 1000,
        data: encode16Crossfade(const [20000, 20000, 20000, 20000]),
      );
      final clamped = crossfadeWavs(
        shortFirst,
        shortSecond,
        crossfadeSeconds: 1,
        equalPower: false,
      );
      final clampedInfo = inspectWav(clamped);
      expect(clampedInfo.frameCount, 4);
      final clampedView = ByteData.sublistView(clamped);
      expect(clampedView.getInt16(44, Endian.little), 10000);
      expect(
        clampedView.getInt16(44 + 3 * 2, Endian.little),
        closeTo(20000, 2),
      );

      expect(
        () => crossfadeWavs(first, second, crossfadeSeconds: 0),
        throwsArgumentError,
      );
      expect(
        () => crossfadeWavs(first, second, crossfadeSeconds: -1),
        throwsArgumentError,
      );
      expect(
        () => crossfadeWavs(first, second, crossfadeSeconds: 601),
        throwsArgumentError,
      );
      expect(
        () => crossfadeWavs(first, second, crossfadeSeconds: double.nan),
        throwsArgumentError,
      );
      expect(
        () => crossfadeWavs(
          first,
          buildWav(
            sampleRate: 2000,
            data: encode16Crossfade(List<int>.filled(10, 100)),
          ),
          crossfadeSeconds: 0.01,
        ),
        throwsArgumentError,
      );
      expect(
        () => crossfadeWavs(
          first,
          buildWav(
            sampleRate: 1000,
            channels: 2,
            data: encode16Crossfade(const [1000, 1000]),
          ),
          crossfadeSeconds: 0.001,
        ),
        throwsArgumentError,
      );
      expect(
        () => crossfadeWavs(
          first,
          buildWav(sampleRate: 1000, bits: 8, data: const [128, 200]),
          crossfadeSeconds: 0.001,
        ),
        throwsArgumentError,
      );
      expect(
        () => crossfadeWavs(
          first,
          buildWav(data: const []),
          crossfadeSeconds: 0.001,
        ),
        throwsArgumentError,
      );
      expect(
        () => crossfadeWavs(
          buildWav(sampleRate: 1000, data: encode16Crossfade(const [1, 2])),
          buildWav(sampleRate: 1000, data: encode16Crossfade(const [3, 4])),
          crossfadeSeconds: 0.0001,
        ),
        throwsArgumentError,
      );
      expect(
        () => crossfadeWavs(
          first,
          buildWav(bits: 64, data: List<int>.filled(16, 0)),
          crossfadeSeconds: 0.001,
        ),
        throwsArgumentError,
      );
      expect(
        () => crossfadeWavs(
          Uint8List.fromList([1, 2, 3]),
          second,
          crossfadeSeconds: 0.001,
        ),
        throwsFormatException,
      );
    });
    test('shifts WAV pitch while preserving duration', () {
      List<int> encode16Pitch(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];

      const sampleRate = 8000;
      const frames = 8000;
      final sine = [
        for (var index = 0; index < frames; index++)
          (math.sin(2 * math.pi * 440 * index / sampleRate) * 16384).round(),
      ];
      final input = buildWav(sampleRate: sampleRate, data: encode16Pitch(sine));
      expect(shiftWavPitch(input, semitones: 0), orderedEquals(input));

      final up = shiftWavPitch(input, semitones: 12);
      final upInfo = inspectWav(up);
      expect(upInfo.frameCount, frames);
      expect(upInfo.sampleRate, sampleRate);
      expect(upInfo.bitsPerSample, 16);
      expect(upInfo.channels, 1);
      final upStats = analyzeWavSpectrum(up);
      expect(upStats.dominantFrequencyHz, closeTo(880, 30));
      expect(upStats.rms, greaterThan(0.1));

      final down = shiftWavPitch(input, semitones: -12);
      expect(inspectWav(down).frameCount, frames);
      final downStats = analyzeWavSpectrum(down);
      expect(downStats.dominantFrequencyHz, closeTo(220, 20));
      expect(downStats.rms, greaterThan(0.1));

      final stereoData = <int>[];
      for (var index = 0; index < 1000; index++) {
        final sample = (math.sin(2 * math.pi * 440 * index / 8000) * 12000)
            .round();
        stereoData.add(sample);
        stereoData.add(sample);
      }
      final stereo = buildWav(
        sampleRate: 8000,
        channels: 2,
        data: encode16Pitch(stereoData),
      );
      final stereoShifted = shiftWavPitch(stereo, semitones: 7);
      final stereoInfo = inspectWav(stereoShifted);
      expect(stereoInfo.channels, 2);
      expect(stereoInfo.frameCount, 1000);

      final floatData = ByteData(1000 * 4);
      for (var index = 0; index < 1000; index++) {
        floatData.setFloat32(
          index * 4,
          math.sin(2 * math.pi * 440 * index / 8000) * 0.5,
          Endian.little,
        );
      }
      final floatWav = buildWav(
        sampleRate: 8000,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatShifted = shiftWavPitch(floatWav, semitones: 7);
      final floatInfo = inspectWav(floatShifted);
      expect(floatInfo.audioFormat, 3);
      expect(floatInfo.frameCount, 1000);

      expect(() => shiftWavPitch(input, semitones: -24.1), throwsArgumentError);
      expect(() => shiftWavPitch(input, semitones: 24.1), throwsArgumentError);
      expect(
        () => shiftWavPitch(input, semitones: double.nan),
        throwsArgumentError,
      );
      expect(
        () => shiftWavPitch(buildWav(data: const []), semitones: 2),
        throwsArgumentError,
      );
      expect(
        () => shiftWavPitch(
          buildWav(formatTag: 2, data: const [1, 2, 3, 4]),
          semitones: 2,
        ),
        throwsFormatException,
      );
      expect(
        () => shiftWavPitch(
          buildWav(bits: 64, data: List<int>.filled(16, 0)),
          semitones: 2,
        ),
        throwsArgumentError,
      );
      expect(
        () => shiftWavPitch(Uint8List.fromList([1, 2, 3]), semitones: 2),
        throwsFormatException,
      );
    });
    test('time-stretches WAV audio while preserving pitch', () {
      List<int> encode16Stretch(List<int> samples) => [
        for (final sample in samples) ...[sample & 0xFF, (sample >> 8) & 0xFF],
      ];

      const sampleRate = 8000;
      const frames = 8000;
      final sine = [
        for (var index = 0; index < frames; index++)
          (math.sin(2 * math.pi * 440 * index / sampleRate) * 16384).round(),
      ];
      final input = buildWav(
        sampleRate: sampleRate,
        data: encode16Stretch(sine),
      );
      expect(stretchWavTime(input, factor: 1), orderedEquals(input));

      final longer = stretchWavTime(input, factor: 1.5);
      final longerInfo = inspectWav(longer);
      expect(longerInfo.frameCount, (frames * 1.5).round());
      expect(longerInfo.sampleRate, sampleRate);
      expect(longerInfo.bitsPerSample, 16);
      expect(longerInfo.channels, 1);
      final longerStats = analyzeWavSpectrum(longer);
      expect(longerStats.dominantFrequencyHz, closeTo(440, 30));
      expect(longerStats.rms, greaterThan(0.1));

      final shorter = stretchWavTime(input, factor: 0.75);
      final shorterInfo = inspectWav(shorter);
      expect(shorterInfo.frameCount, (frames * 0.75).round());
      final shorterStats = analyzeWavSpectrum(shorter);
      expect(shorterStats.dominantFrequencyHz, closeTo(440, 30));
      expect(shorterStats.rms, greaterThan(0.1));

      final stereoData = <int>[];
      for (var index = 0; index < 1000; index++) {
        final sample = (math.sin(2 * math.pi * 440 * index / 8000) * 12000)
            .round();
        stereoData.add(sample);
        stereoData.add(sample);
      }
      final stereo = buildWav(
        sampleRate: 8000,
        channels: 2,
        data: encode16Stretch(stereoData),
      );
      final stereoStretched = stretchWavTime(stereo, factor: 1.5);
      final stereoInfo = inspectWav(stereoStretched);
      expect(stereoInfo.channels, 2);
      expect(stereoInfo.frameCount, 1500);

      final floatData = ByteData(1000 * 4);
      for (var index = 0; index < 1000; index++) {
        floatData.setFloat32(
          index * 4,
          math.sin(2 * math.pi * 440 * index / 8000) * 0.5,
          Endian.little,
        );
      }
      final floatWav = buildWav(
        sampleRate: 8000,
        bits: 32,
        formatTag: 3,
        data: floatData.buffer.asUint8List(),
      );
      final floatStretched = stretchWavTime(floatWav, factor: 0.75);
      final floatInfo = inspectWav(floatStretched);
      expect(floatInfo.audioFormat, 3);
      expect(floatInfo.frameCount, 750);

      expect(() => stretchWavTime(input, factor: 0.24), throwsArgumentError);
      expect(() => stretchWavTime(input, factor: 4.01), throwsArgumentError);
      expect(
        () => stretchWavTime(input, factor: double.nan),
        throwsArgumentError,
      );
      expect(
        () => stretchWavTime(buildWav(data: const []), factor: 1.5),
        throwsArgumentError,
      );
      expect(
        () => stretchWavTime(
          buildWav(formatTag: 2, data: const [1, 2, 3, 4]),
          factor: 1.5,
        ),
        throwsFormatException,
      );
      expect(
        () => stretchWavTime(
          buildWav(bits: 64, data: List<int>.filled(16, 0)),
          factor: 1.5,
        ),
        throwsArgumentError,
      );
      expect(
        () => stretchWavTime(Uint8List.fromList([1, 2, 3]), factor: 1.5),
        throwsFormatException,
      );
    });
    test(
      'renders WAV spectrograms with frequency energy in the right bands',
      () {
        List<int> encode16Spectrogram(List<int> samples) => [
          for (final sample in samples) ...[
            sample & 0xFF,
            (sample >> 8) & 0xFF,
          ],
        ];

        const sampleRate = 8000;
        const frames = 1024;
        List<int> tone(double frequency) => [
          for (var index = 0; index < frames; index++)
            (math.sin(2 * math.pi * frequency * index / sampleRate) * 16384)
                .round(),
        ];
        final lowWav = buildWav(
          sampleRate: sampleRate,
          data: encode16Spectrogram(tone(440)),
        );
        final lowPng = renderWavSpectrogram(
          lowWav,
          width: 64,
          height: 32,
          fftSize: 128,
        );
        expect(lowPng.length, greaterThan(100));
        final lowImage = img.decodeImage(lowPng);
        expect(lowImage, isNotNull);
        expect(lowImage!.width, 64);
        expect(lowImage.height, 32);
        int brightestRow(img.Image image) {
          var bestRow = 0;
          var bestBrightness = -1;
          for (var y = 0; y < image.height; y++) {
            var brightness = 0;
            for (var x = 0; x < image.width; x++) {
              final pixel = image.getPixel(x, y);
              brightness += pixel.r.toInt() + pixel.g.toInt() + pixel.b.toInt();
            }
            if (brightness > bestBrightness) {
              bestBrightness = brightness;
              bestRow = y;
            }
          }
          return bestRow;
        }

        expect(brightestRow(lowImage), greaterThan(16));
        final highWav = buildWav(
          sampleRate: sampleRate,
          data: encode16Spectrogram(tone(3000)),
        );
        final highPng = renderWavSpectrogram(
          highWav,
          width: 64,
          height: 32,
          fftSize: 128,
        );
        final highImage = img.decodeImage(highPng);
        expect(highImage, isNotNull);
        expect(brightestRow(highImage!), lessThan(16));
        expect(
          renderWavSpectrogram(lowWav, width: 64, height: 32, fftSize: 128),
          orderedEquals(lowPng),
        );

        final silentPng = renderWavSpectrogram(
          buildWav(
            sampleRate: sampleRate,
            data: encode16Spectrogram(List<int>.filled(frames, 0)),
          ),
          width: 64,
          height: 32,
          fftSize: 128,
        );
        final silentImage = img.decodeImage(silentPng);
        expect(silentImage, isNotNull);
        expect(silentImage!.width, 64);
        expect(silentImage.getPixel(0, 0).r.toInt(), lessThan(50));

        final stereoData = <int>[];
        for (var index = 0; index < 1000; index++) {
          final sample =
              (math.sin(2 * math.pi * 440 * index / sampleRate) * 12000)
                  .round();
          stereoData.add(sample);
          stereoData.add(sample);
        }
        final stereoPng = renderWavSpectrogram(
          buildWav(
            sampleRate: sampleRate,
            channels: 2,
            data: encode16Spectrogram(stereoData),
          ),
          width: 32,
          height: 32,
          fftSize: 64,
        );
        expect(img.decodeImage(stereoPng), isNotNull);

        final floatData = ByteData(1000 * 4);
        for (var index = 0; index < 1000; index++) {
          floatData.setFloat32(
            index * 4,
            math.sin(2 * math.pi * 440 * index / sampleRate) * 0.5,
            Endian.little,
          );
        }
        final floatPng = renderWavSpectrogram(
          buildWav(
            sampleRate: sampleRate,
            bits: 32,
            formatTag: 3,
            data: floatData.buffer.asUint8List(),
          ),
          width: 32,
          height: 32,
          fftSize: 64,
        );
        expect(img.decodeImage(floatPng), isNotNull);

        expect(
          () => renderWavSpectrogram(lowWav, width: 31),
          throwsArgumentError,
        );
        expect(
          () => renderWavSpectrogram(lowWav, width: 2049),
          throwsArgumentError,
        );
        expect(
          () => renderWavSpectrogram(lowWav, height: 31),
          throwsArgumentError,
        );
        expect(
          () => renderWavSpectrogram(lowWav, height: 1025),
          throwsArgumentError,
        );
        expect(
          () => renderWavSpectrogram(lowWav, fftSize: 60),
          throwsArgumentError,
        );
        expect(
          () => renderWavSpectrogram(lowWav, fftSize: 100),
          throwsArgumentError,
        );
        expect(
          () => renderWavSpectrogram(lowWav, fftSize: 8192),
          throwsArgumentError,
        );
        expect(
          () => renderWavSpectrogram(buildWav(data: const [])),
          throwsArgumentError,
        );
        expect(
          () => renderWavSpectrogram(
            buildWav(formatTag: 2, data: const [1, 2, 3, 4]),
          ),
          throwsFormatException,
        );
        expect(
          () => renderWavSpectrogram(
            buildWav(bits: 64, data: List<int>.filled(16, 0)),
          ),
          throwsArgumentError,
        );
        expect(
          () => renderWavSpectrogram(Uint8List.fromList([1, 2, 3])),
          throwsFormatException,
        );
      },
    );
  });

  group('Base45 codec', () {
    test('encodes and decodes RFC 9285 vectors and binary bytes', () {
      expect(encodeBase45(const <int>[]), '');
      expect(encodeBase45(ascii.encode('AB')), 'BB8');
      expect(encodeBase45(utf8.encode('Hello!!')), '%69 VD92EX0');
      expect(encodeBase45(utf8.encode('A')), 'K1');
      expect(decodeBase45('BB8'), ascii.encode('AB'));
      expect(utf8.decode(decodeBase45('%69 VD92EX0')), 'Hello!!');
      expect(utf8.decode(decodeBase45('K1')), 'A');
      expect(encodeBase45(const [0]), '00');
      expect(decodeBase45('00'), [0]);
      expect(encodeBase45(const [255]), 'U5');
      expect(decodeBase45('U5'), [255]);

      final binary = Uint8List.fromList([0, 1, 44, 45, 255, 254, 128, 7]);
      final encoded = encodeBase45(binary);
      expect(decodeBase45(encoded), binary);
      expect(decodeBase45(''), isEmpty);
    });

    test('rejects invalid Base45 input', () {
      expect(() => decodeBase45('B'), throwsFormatException);
      expect(() => decodeBase45('abc'), throwsFormatException);
      expect(() => decodeBase45('ab'), throwsFormatException);
      expect(() => decodeBase45(':::'), throwsFormatException);
      expect(() => decodeBase45('ZZ'), throwsFormatException);
      expect(() => decodeBase45('~'), throwsFormatException);
    });
  });

  group('.env to JSON converter', () {
    test('parses dotenv comments, quotes, exports, and multiline values', () {
      const input = r'''
# application settings
export API_URL=https://example.com?a=1#frag
NAME="Hello world"
SINGLE='literal \n value'
MULTILINE="line1\nline2"
ACTUAL_MULTI="first
second"
HASH=value#keep # trailing comment
EMPTY=
SPACED = spaced value # comment
ESCAPED="quote \" backslash \\ tab\there"
''';
      final map = parseEnvMap(input);
      expect(map['API_URL'], 'https://example.com?a=1#frag');
      expect(map['NAME'], 'Hello world');
      expect(map['SINGLE'], r'literal \n value');
      expect(map['MULTILINE'], 'line1\nline2');
      expect(map['ACTUAL_MULTI'], 'first\nsecond');
      expect(map['HASH'], 'value#keep');
      expect(map['EMPTY'], '');
      expect(map['SPACED'], 'spaced value');
      expect(map['ESCAPED'], 'quote " backslash \\ tab\there');

      final pretty = envToJsonText(input);
      final decoded = jsonDecode(pretty) as Map<String, dynamic>;
      expect(decoded['NAME'], 'Hello world');
      expect(decoded['MULTILINE'], 'line1\nline2');
      expect(pretty, contains('\n'));
      expect(envToJsonText('A=1', pretty: false), '{"A":"1"}');
      expect(envToJsonText('# only a comment'), '{}');
      expect(envToJsonText('A=1\nA=2'), '{\n  "A": "2"\n}');
    });

    test('converts JSON objects to dotenv and round-trips values', () {
      const json = r'''{
  "APP_NAME": "Dexor",
  "GREETING": "Hello world",
  "MULTILINE": "line1\nline2",
  "QUOTE": "say \"hi\"",
  "URL": "https://example.com/a?b=1&c=2",
  "EMPTY": "",
  "PORT": 8080,
  "DEBUG": true,
  "MISSING": null
}''';
      final env = jsonToEnvText(json);
      expect(env, contains('APP_NAME=Dexor'));
      expect(env, contains('GREETING="Hello world"'));
      expect(env, contains(r'MULTILINE="line1\nline2"'));
      expect(env, contains(r'QUOTE="say \"hi\""'));
      expect(env, contains('URL="https://example.com/a?b=1&c=2"'));
      expect(env, contains('EMPTY='));
      expect(env, contains('PORT=8080'));
      expect(env, contains('DEBUG=true'));
      expect(env, contains('MISSING='));

      final parsed = parseEnvMap(env);
      expect(parsed['APP_NAME'], 'Dexor');
      expect(parsed['GREETING'], 'Hello world');
      expect(parsed['MULTILINE'], 'line1\nline2');
      expect(parsed['QUOTE'], 'say "hi"');
      expect(parsed['URL'], 'https://example.com/a?b=1&c=2');
      expect(parsed['EMPTY'], '');
      expect(parsed['PORT'], '8080');
      expect(parsed['DEBUG'], 'true');
      expect(parsed['MISSING'], '');
      expect(jsonToEnvText(''), '');
    });

    test('rejects malformed dotenv and JSON input', () {
      expect(() => parseEnvMap('INVALID LINE'), throwsFormatException);
      expect(() => parseEnvMap('1BAD=value'), throwsFormatException);
      expect(() => parseEnvMap('FOO="unterminated'), throwsFormatException);
      expect(() => parseEnvMap('FOO="closed" extra'), throwsFormatException);
      expect(() => parseEnvMap('=value'), throwsFormatException);
      expect(() => parseEnvMap('FOO="bad \\" escape'), throwsFormatException);
      expect(() => jsonToEnvText('[]'), throwsFormatException);
      expect(() => jsonToEnvText('{"1BAD":"x"}'), throwsFormatException);
      expect(() => jsonToEnvText('{"NESTED":{"a":1}}'), throwsFormatException);
      expect(() => jsonToEnvText('{"LIST":[1,2]}'), throwsFormatException);
      expect(() => jsonToEnvText('{bad'), throwsFormatException);
    });
  });

  group('Text Readability Analyzer', () {
    test('computes counts and readability scores', () {
      const sample = 'The cat sat on the mat. It was a sunny day!';
      final stats = analyzeReadability(sample);
      expect(stats.words, 11);
      expect(stats.sentences, 2);
      expect(stats.paragraphs, 1);
      expect(stats.characters, sample.length);
      expect(stats.charactersNoSpaces, sample.replaceAll(' ', '').length);
      expect(stats.syllables, 12);
      expect(stats.complexWords, 0);
      expect(stats.readingTimeSeconds, closeTo(3.3, 1e-9));
      expect(stats.readingTimeLabel, '4 sec');
      expect(
        stats.fleschReadingEase,
        closeTo(206.835 - 1.015 * 5.5 - 84.6 * (12 / 11), 1e-6),
      );
      expect(
        stats.fleschKincaidGrade,
        closeTo(0.39 * 5.5 + 11.8 * (12 / 11) - 15.59, 1e-6),
      );
      expect(stats.gunningFog, closeTo(2.2, 1e-6));
      expect(stats.smogIndex, closeTo(3.1291, 1e-6));
      expect(stats.automatedReadabilityIndex.isFinite, isTrue);
      expect(stats.colemanLiauIndex.isFinite, isTrue);
      expect(stats.difficultyLabel, 'Very easy');

      final multi = analyzeReadability('One two three.\n\nFour five!');
      expect(multi.paragraphs, 2);
      expect(multi.sentences, 2);
      expect(multi.words, 5);

      final plain = analyzeReadability('hello world');
      expect(plain.sentences, 1);
      expect(plain.fleschKincaidGrade, closeTo(2.89, 1e-2));

      final empty = analyzeReadability('   ');
      expect(empty.words, 0);
      expect(empty.sentences, 0);
      expect(empty.paragraphs, 0);
      expect(empty.readingTimeLabel, '0 sec');
      expect(empty.difficultyLabel, 'No text');
      expect(analyzeReadability('...').words, 0);
    });

    test('counts syllables with common heuristics', () {
      expect(countSyllables('cat'), 1);
      expect(countSyllables('hello'), 2);
      expect(countSyllables('make'), 1);
      expect(countSyllables('simple'), 2);
      expect(countSyllables('sunny'), 2);
      expect(countSyllables('day'), 1);
      expect(countSyllables('123'), 1);
      expect(countSyllables(''), 1);

      final complex = analyzeReadability(
        'Extraordinary beautiful wonderful. Simple.',
      );
      expect(complex.complexWords, greaterThan(0));
      expect(complex.syllables, greaterThan(complex.words));
      expect(complex.readingTimeSeconds, closeTo(complex.words * 0.3, 1e-9));
    });
  });

  group('Color Converter', () {
    test('parses and formats HEX, RGB, HSL, HSV, and CMYK values', () {
      final red = parseColorValue('#f00');
      expect(red.r, 255);
      expect(red.g, 0);
      expect(red.b, 0);
      expect(colorToHex(red), '#FF0000');
      expect(colorToRgb(red), 'rgb(255, 0, 0)');
      expect(colorToHsl(red), 'hsl(0, 100%, 50%)');
      expect(colorToHsv(red), 'hsv(0, 100%, 100%)');
      expect(colorToCmyk(red), 'cmyk(0%, 100%, 100%, 0%)');

      expect(colorToHex(parseColorValue('rgb(59, 130, 246)')), '#3B82F6');
      expect(colorToHex(parseColorValue('rgba(255, 0, 0, 0.5)')), '#FF0000');
      expect(colorToHex(parseColorValue('rgb(255 0 0)')), '#FF0000');
      expect(colorToHex(parseColorValue('hsl(120, 100%, 50%)')), '#00FF00');
      expect(colorToHex(parseColorValue('hsv(240, 100%, 100%)')), '#0000FF');
      expect(colorToHex(parseColorValue('#abcd')), '#AABBCC');
      expect(colorToHex(parseColorValue('#11223344')), '#112233');
      expect(colorToHex(parseColorValue('  #3b82f6  ')), '#3B82F6');

      final cyan = parseColorValue('#00FFFF');
      expect(colorToHsl(cyan), 'hsl(180, 100%, 50%)');
      expect(colorToHsv(cyan), 'hsv(180, 100%, 100%)');
      expect(colorToCmyk(cyan), 'cmyk(100%, 0%, 0%, 0%)');
      final gray = parseColorValue('#808080');
      expect(colorToHsl(gray), 'hsl(0, 0%, 50%)');
      expect(colorToHsv(gray), 'hsv(0, 0%, 50%)');
      expect(colorToCmyk(gray), 'cmyk(0%, 0%, 0%, 50%)');
      expect(colorToCmyk(parseColorValue('#000000')), 'cmyk(0%, 0%, 0%, 100%)');
      expect(colorToCmyk(parseColorValue('#FFFFFF')), 'cmyk(0%, 0%, 0%, 0%)');
    });

    test('rejects invalid color input', () {
      expect(() => parseColorValue(''), throwsFormatException);
      expect(() => parseColorValue('#12'), throwsFormatException);
      expect(() => parseColorValue('rgb(256, 0, 0)'), throwsFormatException);
      expect(() => parseColorValue('rgb(0, 0)'), throwsFormatException);
      expect(() => parseColorValue('hsl(0, 120%, 50%)'), throwsFormatException);
      expect(() => parseColorValue('hsv(0, 50%, -1%)'), throwsFormatException);
      expect(() => parseColorValue('rgba(0, 0, 0, 2)'), throwsFormatException);
      expect(() => parseColorValue('notacolor'), throwsFormatException);
    });
  });

  group('SQL INSERT Extractor', () {
    test(
      'extracts rows with escapes, comments, types, and CSV/JSON output',
      () {
        const sql = r'''
-- dump header
CREATE TABLE ignored (id int);
INSERT INTO users (id, name, active, score, note) VALUES
  (1, 'Alice', TRUE, 9.5, NULL),
  (2, 'O''Brien', FALSE, -3, 'line1
line2');
INSERT INTO `users` (`id`, `name`, `active`, `score`, `note`) VALUES (3, "Charlie, Jr.", TRUE, 0, '');
INSERT INTO users VALUES (4, 'Dana', false, 1.0, 'x');
''';
        final tables = extractSqlInsertTables(sql);
        expect(tables, hasLength(1));
        final users = tables.first;
        expect(users.table, 'users');
        expect(users.columns, ['id', 'name', 'active', 'score', 'note']);
        expect(users.rows, hasLength(4));
        expect(users.rows[0], [1, 'Alice', true, 9.5, null]);
        expect(users.rows[1], [2, "O'Brien", false, -3, 'line1\nline2']);
        expect(users.rows[2], [3, 'Charlie, Jr.', true, 0, '']);
        expect(users.rows[3], [4, 'Dana', false, 1.0, 'x']);

        final csv = sqlInsertsToCsv(sql);
        final lines = csv.split('\n');
        expect(lines.first, 'id,name,active,score,note');
        expect(csv, contains("2,O'Brien,false,-3,\"line1\nline2\""));
        expect(csv, contains('3,"Charlie, Jr.",true,0,'));
        expect(csv, isNot(endsWith('\n')));

        final jsonText = sqlInsertsToJson(sql);
        final decoded = jsonDecode(jsonText) as List<dynamic>;
        expect(decoded, hasLength(4));
        final first = decoded.first as Map<String, dynamic>;
        expect(first['id'], 1);
        expect(first['name'], 'Alice');
        expect(first['active'], true);
        expect(first['score'], 9.5);
        expect(first['note'], isNull);
        final second = decoded[1] as Map<String, dynamic>;
        expect(second['name'], "O'Brien");
        expect(second['note'], 'line1\nline2');
        expect(sqlInsertsToJson(sql, pretty: false), isNot(contains('\n  ')));
      },
    );

    test('supports multiple tables, quoted names, and implicit columns', () {
      const sql = r'''
INSERT INTO "order items" ("id", "name") VALUES (1, 'A'), (2, 'B');
INSERT INTO logs (id, message) VALUES (1, 'hello');
INSERT INTO logs VALUES (2, 'world');
INSERT OR REPLACE INTO logs (id, message) VALUES (3, 'again');
REPLACE INTO logs VALUES (4, 'last');
''';
      final tables = extractSqlInsertTables(sql);
      expect(tables.map((table) => table.table).toList(), [
        'order items',
        'logs',
      ]);
      expect(tables.first.columns, ['id', 'name']);
      expect(tables.first.rows, [
        [1, 'A'],
        [2, 'B'],
      ]);
      expect(tables[1].columns, ['id', 'message']);
      expect(tables[1].rows, [
        [1, 'hello'],
        [2, 'world'],
        [3, 'again'],
        [4, 'last'],
      ]);
      expect(sqlInsertsToCsv(sql, table: 'order items'), 'id,name\n1,A\n2,B');
      final logsJson =
          jsonDecode(sqlInsertsToJson(sql, table: 'logs')) as List<dynamic>;
      expect(logsJson, hasLength(4));
      expect((logsJson.last as Map<String, dynamic>)['message'], 'last');
      expect(
        () => sqlInsertsToCsv(sql, table: 'missing'),
        throwsFormatException,
      );
    });

    test('rejects invalid or unsupported SQL', () {
      expect(() => extractSqlInsertTables(''), throwsFormatException);
      expect(
        () => extractSqlInsertTables('CREATE TABLE t (id int);'),
        throwsFormatException,
      );
      expect(
        () => extractSqlInsertTables('INSERT INTO t (id, name) VALUES (1);'),
        throwsFormatException,
      );
      expect(
        () => extractSqlInsertTables("INSERT INTO t VALUES ('unterminated);"),
        throwsFormatException,
      );
      expect(
        () => extractSqlInsertTables('INSERT INTO t VALUES (hello);'),
        throwsFormatException,
      );
      expect(
        () => extractSqlInsertTables('INSERT INTO t VALUES ();'),
        throwsFormatException,
      );
    });
  });

  group('basE91 codec', () {
    test('encodes and decodes known vectors and binary bytes', () {
      expect(encodeBase91(const <int>[]), '');
      expect(encodeBase91(ascii.encode('A')), '%A');
      expect(encodeBase91(ascii.encode('AB')), 'fGC');
      expect(encodeBase91(ascii.encode('Hello')), '>OwJh>A');
      expect(encodeBase91(ascii.encode('Hello!!')), '>OwJh>gGC');
      expect(encodeBase91(ascii.encode('test')), 'fPNKd');
      expect(decodeBase91('%A'), ascii.encode('A'));
      expect(utf8.decode(decodeBase91('>OwJh>A')), 'Hello');
      expect(decodeBase91('fPNKd'), ascii.encode('test'));
      final binary = Uint8List.fromList(
        List<int>.generate(64, (index) => (index * 37 + 11) & 0xFF),
      );
      final encoded = encodeBase91(binary);
      expect(decodeBase91(encoded), binary);
      expect(base91Alphabet.length, 91);
      expect(decodeBase91(''), isEmpty);
    });

    test('rejects invalid Base91 characters', () {
      expect(() => decodeBase91(' '), throwsFormatException);
      expect(() => decodeBase91('fPNK d'), throwsFormatException);
      expect(() => decodeBase91('é'), throwsFormatException);
    });
  });

  group('NanoID Generator', () {
    test(
      'generates IDs with presets, custom alphabets, and deterministic random',
      () {
        final id = generateNanoId();
        expect(id.length, 21);
        expect(
          id.codeUnits.every(
            (unit) => nanoIdUrlAlphabet.codeUnits.contains(unit),
          ),
          isTrue,
        );
        final alphanumeric = generateNanoId(
          size: 32,
          alphabet: nanoIdAlphanumericAlphabet,
        );
        expect(alphanumeric.length, 32);
        expect(
          alphanumeric.codeUnits.every(
            (unit) => nanoIdAlphanumericAlphabet.codeUnits.contains(unit),
          ),
          isTrue,
        );
        final hex = generateNanoId(size: 20, alphabet: nanoIdHexAlphabet);
        expect(RegExp(r'^[0-9a-f]{20}$').hasMatch(hex), isTrue);
        final custom = generateNanoId(size: 50, alphabet: 'XYZ');
        expect(RegExp(r'^[XYZ]{50}$').hasMatch(custom), isTrue);

        final unicode = generateNanoId(size: 5, alphabet: 'αβγ');
        expect(unicode.runes.length, 5);
        final greek = 'αβγ'.runes.toSet();
        expect(unicode.runes.every(greek.contains), isTrue);

        final first = generateNanoId(
          size: 16,
          alphabet: nanoIdHexAlphabet,
          random: math.Random(42),
        );
        final second = generateNanoId(
          size: 16,
          alphabet: nanoIdHexAlphabet,
          random: math.Random(42),
        );
        expect(first, second);

        final ids = generateNanoIds(count: 20, size: 21);
        expect(ids, hasLength(20));
        expect(ids.every((value) => value.length == 21), isTrue);
        expect(ids.toSet(), hasLength(20));
        expect(
          generateNanoIds(count: 2, size: 4, alphabet: 'AB'),
          hasLength(2),
        );
      },
    );

    test('validates size, count, and alphabet', () {
      expect(() => generateNanoId(size: 0), throwsArgumentError);
      expect(() => generateNanoId(size: 257), throwsArgumentError);
      expect(() => generateNanoId(alphabet: ''), throwsArgumentError);
      expect(
        () => generateNanoId(alphabet: List<String>.filled(257, 'A').join()),
        throwsArgumentError,
      );
      expect(() => generateNanoIds(count: 0), throwsArgumentError);
      expect(() => generateNanoIds(count: 101), throwsArgumentError);

      expect(
        generateNanoId(size: 21, alphabet: 'A'),
        List<String>.filled(21, 'A').join(),
      );
    });
  });

  group('HTTP Header Parser', () {
    test(
      'parses requests with cookies, repeated headers, and query params',
      () {
        const raw =
            'GET /search?q=flutter&tag=pdf&tag=dart HTTP/1.1\r\n'
            'Host: example.com\r\n'
            'User-Agent: Dexor\r\n'
            'Cookie: session=abc123; theme=dark\r\n'
            'X-Test: one\r\n'
            'X-Test: two\r\n'
            '\r\n'
            'ignored body';
        final message = parseHttpMessage(raw);
        expect(message.isRequest, isTrue);
        expect(message.isResponse, isFalse);
        expect(message.typeLabel, 'Request');
        expect(message.method, 'GET');
        expect(message.target, '/search?q=flutter&tag=pdf&tag=dart');
        expect(message.version, 'HTTP/1.1');
        expect(message.statusCode, isNull);
        expect(message.headers, hasLength(5));
        expect(message.headerValue('host'), 'example.com');
        expect(message.headerValue('missing'), isNull);
        expect(message.headerValues('X-Test'), ['one', 'two']);
        expect(message.cookies, {'session': 'abc123', 'theme': 'dark'});
        expect(message.query, {
          'q': ['flutter'],
          'tag': ['pdf', 'dart'],
        });

        final jsonText = httpMessageToJson(message);
        final decoded = jsonDecode(jsonText) as Map<String, dynamic>;
        expect(decoded['type'], 'request');
        expect(decoded['method'], 'GET');
        expect(decoded['target'], '/search?q=flutter&tag=pdf&tag=dart');
        expect(decoded['headers'], hasLength(5));
        final headerMap = decoded['headerMap'] as Map<String, dynamic>;
        expect(headerMap['X-Test'], ['one', 'two']);
        expect(decoded['cookies'], {'session': 'abc123', 'theme': 'dark'});
        expect(
          httpMessageToJson(message, pretty: false),
          isNot(contains('\n')),
        );
      },
    );

    test('parses responses, folded headers, and header-only blocks', () {
      const response =
          'HTTP/1.1 404 Not Found\r\n'
          'Content-Type: application/json\r\n'
          'Content-Length: 0\r\n'
          'Set-Cookie: a=1\r\n';
      final parsed = parseHttpMessage(response);
      expect(parsed.isResponse, isTrue);
      expect(parsed.typeLabel, 'Response');
      expect(parsed.statusCode, 404);
      expect(parsed.reasonPhrase, 'Not Found');
      expect(parsed.version, 'HTTP/1.1');
      expect(parsed.headers, hasLength(3));
      expect(parsed.headerValue('content-type'), 'application/json');
      expect(parsed.cookies, isEmpty);

      const folded = 'HTTP/1.1 200 OK\nX-Long: first\n\tsecond\n  third\n';
      final foldedMessage = parseHttpMessage(folded);
      expect(foldedMessage.statusCode, 200);
      expect(foldedMessage.reasonPhrase, 'OK');
      expect(foldedMessage.headerValue('x-long'), 'first second third');

      const headersOnly = 'Host: example.com\nAccept: */*\nX-Rate: 10';
      final headersMessage = parseHttpMessage(headersOnly);
      expect(headersMessage.isRequest, isFalse);
      expect(headersMessage.isResponse, isFalse);
      expect(headersMessage.typeLabel, 'Headers');
      expect(headersMessage.headers, hasLength(3));
      expect(headersMessage.headerValue('accept'), '*/*');
      expect(headersMessage.query, isEmpty);
      expect(headersMessage.cookies, isEmpty);
    });

    test('rejects malformed HTTP header input', () {
      expect(() => parseHttpMessage(''), throwsFormatException);
      expect(() => parseHttpMessage('   \n\t'), throwsFormatException);
      expect(() => parseHttpMessage('Not a start line'), throwsFormatException);
      expect(
        () => parseHttpMessage('HTTP/1.1 999 Oops\nHost: example.com'),
        throwsFormatException,
      );
      expect(
        () => parseHttpMessage('GET / HTTP/1.1\nBadHeader\n'),
        throwsFormatException,
      );
      expect(
        () => parseHttpMessage('GET / HTTP/1.1\nBad Name: value\n'),
        throwsFormatException,
      );
      expect(
        () => parseHttpMessage('GET / HTTP/1.1\n: value\n'),
        throwsFormatException,
      );
      expect(
        () => parseHttpMessage('GET / HTTP/1.1\n  folded-first\n'),
        throwsFormatException,
      );
    });
  });

  group('Date Formatter', () {
    test('parses ISO, Unix seconds/ms/us, fractional, and YYYYMMDD input', () {
      final iso = parseDateInput('2024-01-02T03:04:05Z');
      expect(iso.isUtc, isTrue);
      expect(iso, DateTime.utc(2024, 1, 2, 3, 4, 5));

      final seconds = parseDateInput('1704164645');
      expect(seconds.toUtc(), DateTime.utc(2024, 1, 2, 3, 4, 5));

      final millis = parseDateInput('1704164645000');
      expect(millis.toUtc(), DateTime.utc(2024, 1, 2, 3, 4, 5));

      final micros = parseDateInput('1704164645000000');
      expect(micros.toUtc(), DateTime.utc(2024, 1, 2, 3, 4, 5));

      final fractional = parseDateInput('1704164645.5');
      expect(fractional.toUtc(), DateTime.utc(2024, 1, 2, 3, 4, 5, 500));

      final compact = parseDateInput('20240102');
      expect(compact.year, 2024);
      expect(compact.month, 1);
      expect(compact.day, 2);

      final spaced = parseDateInput('2024-01-02 03:04:05');
      expect(spaced.year, 2024);
      expect(spaced.month, 1);
      expect(spaced.day, 2);
      expect(spaced.hour, 3);
      expect(spaced.minute, 4);
      expect(spaced.second, 5);
    });

    test('formats custom patterns and RFC 2822 output', () {
      final date = DateTime.utc(2024, 1, 2, 3, 4, 5, 6);
      expect(
        formatDateWithPattern(date, 'YYYY-MM-DD HH:mm:ss.SSS'),
        '2024-01-02 03:04:05.006',
      );
      expect(
        formatDateWithPattern(date, 'ddd, DD MMM YYYY hh:mm:ss A Z'),
        'Tue, 02 Jan 2024 03:04:05 AM +00:00',
      );
      expect(
        formatDateWithPattern(date, 'dddd MMMM D H m s a'),
        'Tuesday January 2 3 4 5 am',
      );
      expect(
        formatDateWithPattern(DateTime.utc(2024, 1, 1, 0, 30), 'hh:mm A'),
        '12:30 AM',
      );
      expect(
        formatDateWithPattern(DateTime.utc(2024, 1, 1, 12, 30), 'hh:mm A'),
        '12:30 PM',
      );
      expect(
        formatDateWithPattern(DateTime.utc(2024, 1, 1, 13, 5), 'hh:mm A'),
        '01:05 PM',
      );
      expect(
        formatDateWithPattern(DateTime.utc(2024, 1, 2), 'YY M D', utc: true),
        '24 1 2',
      );
      expect(
        dateToRfc2822(DateTime.utc(2024, 1, 2, 3, 4, 5), utc: true),
        'Tue, 02 Jan 2024 03:04:05 +0000',
      );
    });

    test('rejects invalid date input', () {
      expect(() => parseDateInput(''), throwsFormatException);
      expect(() => parseDateInput('   '), throwsFormatException);
      expect(() => parseDateInput('not a date'), throwsFormatException);
      expect(() => parseDateInput('20241340'), throwsFormatException);
      expect(() => parseDateInput('20240230'), throwsFormatException);
      expect(() => parseDateInput('2024-13-01'), throwsFormatException);
    });
  });

  group('YAML Formatter', () {
    test('validates, formats, and sorts YAML keys', () {
      const input =
          'name:   Dexor\nnested:\n    b: 2\n    a: 1\nitems:\n  - z\n  - a\n';
      final formatted = formatYamlText(input);
      expect(formatted, contains('name: Dexor'));
      expect(formatted, contains('items:'));
      expect(formatted.indexOf('- z'), lessThan(formatted.indexOf('- a')));
      expect(formatYamlText(formatted), formatted);
      expect(formatYamlText('   '), '');
      expect(formatYamlText('- one\n- two'), '- one\n- two');

      final sorted = formatYamlText(input, sortKeys: true);
      expect(sorted.indexOf('a: 1'), lessThan(sorted.indexOf('b: 2')));
      expect(formatYamlText(sorted, sortKeys: true), sorted);
    });

    test('rejects invalid YAML', () {
      expect(() => formatYamlText('a: 1\n  b: 2'), throwsFormatException);
      expect(() => formatYamlText('a: 1\n- item'), throwsFormatException);
    });
  });

  group('IPv6 Subnet Calculator', () {
    test('parses, compresses, expands, and classifies IPv6 addresses', () {
      final expanded = parseIpv6Address(
        '2001:0db8:0000:0000:0000:0000:0000:0001',
      );
      expect(expanded.compressed, '2001:db8::1');
      expect(expanded.expanded, '2001:0db8:0000:0000:0000:0000:0000:0001');
      expect(expanded.typeLabel, 'Documentation');
      expect(
        parseIpv6Address('2606:4700:4700::1111').typeLabel,
        'Global unicast',
      );

      final unspecified = parseIpv6Address('::');
      expect(unspecified.compressed, '::');
      expect(unspecified.typeLabel, 'Unspecified');
      expect(unspecified.expanded, '0000:0000:0000:0000:0000:0000:0000:0000');

      final loopback = parseIpv6Address('0:0:0:0:0:0:0:1');
      expect(loopback.compressed, '::1');
      expect(loopback.typeLabel, 'Loopback');

      expect(parseIpv6Address('fe80::1').typeLabel, 'Link-local unicast');
      expect(parseIpv6Address('fc00::1').typeLabel, 'Unique local (ULA)');
      expect(parseIpv6Address('ff02::1').typeLabel, 'Multicast');
      expect(parseIpv6Address('1:2:3:4:5:6:7:0').compressed, '1:2:3:4:5:6:7:0');
      expect(parseIpv6Address('1:2:3:4:5:6:7::').compressed, '1:2:3:4:5:6:7:0');

      final mapped = parseIpv6Address('::ffff:192.0.2.128');
      expect(mapped.compressed, '::ffff:c000:280');
      expect(mapped.expanded, '0000:0000:0000:0000:0000:ffff:c000:0280');
      expect(mapped.isIPv4Mapped, isTrue);
      expect(mapped.ipv4Mapped, '192.0.2.128');
      expect(mapped.typeLabel, 'IPv4-mapped');
      expect(
        parseIpv6Address('2001:0db8::192.0.2.1').compressed,
        '2001:db8::c000:201',
      );

      final zoned = parseIpv6Address('fe80::1%eth0');
      expect(zoned.zone, 'eth0');
      expect(zoned.compressed, 'fe80::1');
      expect(zoned.toString(), 'fe80::1%eth0');
      expect(zoned.reverseDns.endsWith('.ip6.arpa'), isTrue);
      expect(zoned.reverseDns, startsWith('1.0.0.0.'));
    });

    test('calculates IPv6 subnet network, mask, range, and count', () {
      final subnet = parseIpv6Cidr('2001:db8::1/64');
      expect(subnet.prefixLength, 64);
      expect(subnet.networkLabel, '2001:db8::/64');
      expect(subnet.network.compressed, '2001:db8::');
      expect(subnet.mask.compressed, 'ffff:ffff:ffff:ffff::');
      expect(subnet.first.compressed, '2001:db8::');
      expect(subnet.last.compressed, '2001:db8::ffff:ffff:ffff:ffff');
      expect(subnet.rangeLabel, '2001:db8:: – 2001:db8::ffff:ffff:ffff:ffff');
      expect(subnet.addressCount, BigInt.parse('18446744073709551616'));

      final host = parseIpv6Cidr('::1');
      expect(host.prefixLength, 128);
      expect(host.addressCount, BigInt.one);
      expect(host.network.compressed, '::1');
      expect(host.rangeLabel, '::1 – ::1');

      final thirtyTwo = parseIpv6Cidr('2001:db8::/32');
      expect(thirtyTwo.addressCount, BigInt.one << 96);
      expect(
        thirtyTwo.last.compressed,
        '2001:db8:ffff:ffff:ffff:ffff:ffff:ffff',
      );

      final all = parseIpv6Cidr('::/0');
      expect(all.networkLabel, '::/0');
      expect(all.mask.compressed, '::');
      expect(all.last.compressed, 'ffff:ffff:ffff:ffff:ffff:ffff:ffff:ffff');
      expect(all.addressCount, BigInt.one << 128);
    });

    test('rejects invalid IPv6 addresses and CIDR blocks', () {
      for (final invalid in [
        '',
        '2001:db8:::1',
        '2001:db8::1::2',
        '1:2:3:4:5:6:7:8:9',
        '12345::1',
        'gggg::1',
        '1:2:3:4:5:6:7:8::',
        '::ffff:999.1.1.1',
        'fe80::1%',
      ]) {
        expect(
          () => parseIpv6Address(invalid),
          throwsFormatException,
          reason: invalid,
        );
      }
      for (final invalid in [
        '',
        '2001:db8::1/129',
        '2001:db8::1/-1',
        '2001:db8::1/abc',
        '2001:db8::1/64/64',
        'fe80::1%eth0/64',
      ]) {
        expect(
          () => parseIpv6Cidr(invalid),
          throwsFormatException,
          reason: invalid,
        );
      }
    });
  });

  group('HTML Table ↔ CSV', () {
    test(
      'extracts HTML tables with entities, attributes, and multiple tables',
      () {
        const html = '''
<div>Before</div>
<TABLE border="1">
  <TR><TH>Name</TH><TH>Note</TH></TR>
  <tr><td class="x">Alice</td><td>Likes &lt;code&gt; &amp; tea</td></tr>
  <tr><td colspan="2">Bob<br>Builder</td></tr>
</TABLE>
<table><tr><td>Second</td><td>Table</td></tr></table>
''';
        final tables = extractHtmlTables(html);
        expect(tables, hasLength(2));
        expect(tables[0], [
          ['Name', 'Note'],
          ['Alice', 'Likes <code> & tea'],
          ['Bob Builder'],
        ]);
        expect(tables[1], [
          ['Second', 'Table'],
        ]);
        expect(
          htmlTableToCsv(html),
          'Name,Note\nAlice,Likes <code> & tea\nBob Builder',
        );
        expect(htmlTableToCsv(html, tableIndex: 1), 'Second,Table');
        expect(
          htmlTableToCsv(html, delimiter: '\t', tableIndex: 1),
          'Second\tTable',
        );
        expect(
          () => htmlTableToCsv('<div>no table</div>'),
          throwsFormatException,
        );
        expect(
          () => htmlTableToCsv(html, tableIndex: 2),
          throwsFormatException,
        );
        expect(extractHtmlTables(''), isEmpty);
      },
    );

    test('converts CSV rows to an HTML table and back', () {
      const csv = 'Name,Notes\nAlice,"Likes <code> & tea"\nBob,"Line1, line2"';
      final html = csvToHtmlTable(csv);
      expect(html, contains('<table>'));
      expect(html, contains('<thead>'));
      expect(html, contains('<th>Name</th><th>Notes</th>'));
      expect(
        html,
        contains('<td>Alice</td><td>Likes &lt;code&gt; &amp; tea</td>'),
      );
      expect(html, contains('<td>Bob</td><td>Line1, line2</td>'));
      expect(html, endsWith('</table>'));
      expect(extractHtmlTables(html).first, [
        ['Name', 'Notes'],
        ['Alice', 'Likes <code> & tea'],
        ['Bob', 'Line1, line2'],
      ]);

      final semicolon = csvToHtmlTable('A;B\n1;2', delimiter: ';');
      expect(semicolon, contains('<tr><td>1</td><td>2</td></tr>'));
      final padded = csvToHtmlTable('A,B\n1');
      expect(padded, contains('<tr><td>1</td><td></td></tr>'));

      expect(() => csvToHtmlTable(''), throwsFormatException);
      expect(() => csvToHtmlTable('a,"unterminated'), throwsFormatException);
      expect(() => csvToHtmlTable('a,b', delimiter: 'ab'), throwsArgumentError);
      expect(
        () => htmlTableToCsv('<table></table>', delimiter: 'ab'),
        throwsArgumentError,
      );
    });
  });

  group('NATO Phonetic Converter', () {
    test('spells letters and digits with word separators', () {
      expect(
        textToNatoPhonetic('Hello World 42'),
        'Hotel Echo Lima Lima Oscar / Whiskey Oscar Romeo Lima Delta / Four Two',
      );
      expect(
        textToNatoPhonetic('ABC xyz'),
        'Alfa Bravo Charlie / X-ray Yankee Zulu',
      );
      expect(textToNatoPhonetic('NATO 5'), 'November Alfa Tango Oscar / Five');
      expect(textToNatoPhonetic('A! B?'), 'Alfa / Bravo');
      expect(
        textToNatoPhonetic('Line1\nLine2'),
        'Lima India November Echo One\nLima India November Echo Two',
      );
      expect(textToNatoPhonetic(''), '');
      expect(textToNatoPhonetic('   '), '');
      expect(textToNatoPhonetic('---'), '');
    });
  });
  group('GraphQL Formatter', () {
    test('formats queries, fragments, aliases, directives, and comments', () {
      const query = 'query GetUser(\$id: ID!) { user(id: \$id) { id name } }';
      expect(
        formatGraphQl(query),
        'query GetUser(\$id: ID!) {\n'
        '  user(id: \$id) {\n'
        '    id\n'
        '    name\n'
        '  }\n'
        '}',
      );
      expect(
        minifyGraphQl(query),
        'query GetUser(\$id:ID!){user(id:\$id){id name}}',
      );

      const complex = '''
# Fetch a user
query UserCard(\$id: ID!, \$withEmail: Boolean = false) {
  profile: user(id: \$id) @include(if: \$withEmail) {
    id
    ...UserFields
    ... on Admin { role }
  }
  search(filter: { term: "ada", active: true }) { id }
}
fragment UserFields on User { name email }
''';
      expect(
        formatGraphQl(complex),
        '# Fetch a user\n'
        'query UserCard(\$id: ID!, \$withEmail: Boolean = false) {\n'
        '  profile: user(id: \$id) @include(if: \$withEmail) {\n'
        '    id\n'
        '    ...UserFields\n'
        '    ... on Admin {\n'
        '      role\n'
        '    }\n'
        '  }\n'
        '  search(filter: {term: "ada", active: true}) {\n'
        '    id\n'
        '  }\n'
        '}\n'
        'fragment UserFields on User {\n'
        '  name\n'
        '  email\n'
        '}',
      );
      expect(
        minifyGraphQl(complex),
        'query UserCard(\$id:ID! \$withEmail:Boolean=false)'
        '{profile:user(id:\$id)@include(if:\$withEmail){id ...UserFields '
        '... on Admin{role}} search(filter:{term:"ada" active:true}){id}} '
        'fragment UserFields on User{name email}',
      );

      expect(formatGraphQl('query { empty { } }'), 'query {\n  empty {}\n}');
      expect(
        minifyGraphQl('query { f(s: """a "quoted" text""", n: -1.5e2) }'),
        'query{f(s:"""a "quoted" text""" n:-1.5e2)}',
      );
      expect(formatGraphQl(''), '');
      expect(minifyGraphQl('  # only a comment'), '');
      expect(
        formatGraphQl('query { field(arg: [1, 2, 3]) { id } }'),
        'query {\n  field(arg: [1, 2, 3]) {\n    id\n  }\n}',
      );
    });

    test('rejects malformed GraphQL tokens', () {
      expect(
        () => formatGraphQl('query { field(arg: "unterminated) }'),
        throwsFormatException,
      );
      expect(
        () => formatGraphQl('query { field(arg: """unterminated) }'),
        throwsFormatException,
      );
      expect(
        () => formatGraphQl('query { field(arg: 01) }'),
        throwsFormatException,
      );
      expect(
        () => formatGraphQl('query { field(arg: -) }'),
        throwsFormatException,
      );
      expect(() => formatGraphQl('query { field; }'), throwsFormatException);
      expect(
        () => minifyGraphQl('query { field(arg: 1.2.3) }'),
        throwsFormatException,
      );
    });
  });

  group('User-Agent Parser', () {
    test(
      'parses desktop and mobile browsers, engines, and operating systems',
      () {
        const chrome =
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
            'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 '
            'Safari/537.36';
        final chromeResult = parseUserAgent(chrome);
        expect(chromeResult.raw, chrome);
        expect(chromeResult.browserName, 'Chrome');
        expect(chromeResult.browserVersion, '120.0.0.0');
        expect(chromeResult.engineName, 'Blink');
        expect(chromeResult.engineVersion, '120.0.0.0');
        expect(chromeResult.osName, 'Windows');
        expect(chromeResult.osVersion, '10/11');
        expect(chromeResult.deviceType, 'Desktop');
        expect(chromeResult.isBot, isFalse);
        expect(chromeResult.vendor, '');
        expect(chromeResult.model, '');

        final safariIphone = parseUserAgent(
          'Mozilla/5.0 (iPhone; CPU iPhone OS 17_2 like Mac OS X) '
          'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.2 '
          'Mobile/15E148 Safari/604.1',
        );
        expect(safariIphone.browserName, 'Safari');
        expect(safariIphone.browserVersion, '17.2');
        expect(safariIphone.engineName, 'WebKit');
        expect(safariIphone.engineVersion, '605.1.15');
        expect(safariIphone.osName, 'iOS');
        expect(safariIphone.osVersion, '17.2');
        expect(safariIphone.deviceType, 'Mobile');
        expect(safariIphone.vendor, 'Apple');
        expect(safariIphone.model, 'iPhone');

        final safariMac = parseUserAgent(
          'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) '
          'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.1 '
          'Safari/605.1.15',
        );
        expect(safariMac.browserName, 'Safari');
        expect(safariMac.osName, 'macOS');
        expect(safariMac.osVersion, '10.15.7');
        expect(safariMac.deviceType, 'Desktop');

        final firefox = parseUserAgent(
          'Mozilla/5.0 (X11; Ubuntu; Linux x86_64; rv:121.0) '
          'Gecko/20100101 Firefox/121.0',
        );
        expect(firefox.browserName, 'Firefox');
        expect(firefox.browserVersion, '121.0');
        expect(firefox.engineName, 'Gecko');
        expect(firefox.engineVersion, '20100101');
        expect(firefox.osName, 'Linux');
        expect(firefox.deviceType, 'Desktop');

        final edge = parseUserAgent(
          'Mozilla/5.0 (Windows NT 6.1; Win64; x64) '
          'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 '
          'Safari/537.36 Edg/120.0.0.0',
        );
        expect(edge.browserName, 'Edge');
        expect(edge.browserVersion, '120.0.0.0');
        expect(edge.engineName, 'Blink');
        expect(edge.engineVersion, '120.0.0.0');
        expect(edge.osName, 'Windows');
        expect(edge.osVersion, '7');

        final opera = parseUserAgent(
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
          'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/119.0.0.0 '
          'Safari/537.36 OPR/105.0.0.0',
        );
        expect(opera.browserName, 'Opera');
        expect(opera.browserVersion, '105.0.0.0');
        expect(opera.engineVersion, '119.0.0.0');

        final samsung = parseUserAgent(
          'Mozilla/5.0 (Linux; Android 13; SM-X710 Build/TP1A.220624.014) '
          'AppleWebKit/537.36 (KHTML, like Gecko) '
          'SamsungBrowser/23.0 Chrome/115.0.0.0 Safari/537.36',
        );
        expect(samsung.browserName, 'Samsung Internet');
        expect(samsung.browserVersion, '23.0');
        expect(samsung.osName, 'Android');
        expect(samsung.osVersion, '13');
        expect(samsung.deviceType, 'Tablet');
        expect(samsung.vendor, 'Samsung');
        expect(samsung.model, 'SM-X710');
      },
    );

    test('parses Android phones, bots, clients, and rejects empty input', () {
      final pixel = parseUserAgent(
        'Mozilla/5.0 (Linux; Android 14; Pixel 8 Pro Build/AP2A.240805.005; '
        'wv) AppleWebKit/537.36 (KHTML, like Gecko) Version/4.0 '
        'Chrome/126.0.6478.122 Mobile Safari/537.36',
      );
      expect(pixel.browserName, 'Chrome');
      expect(pixel.browserVersion, '126.0.6478.122');
      expect(pixel.engineName, 'Blink');
      expect(pixel.osName, 'Android');
      expect(pixel.osVersion, '14');
      expect(pixel.deviceType, 'Mobile');
      expect(pixel.vendor, 'Google');
      expect(pixel.model, 'Pixel 8 Pro');

      final googlebot = parseUserAgent(
        'Mozilla/5.0 (compatible; Googlebot/2.1; '
        '+http://www.google.com/bot.html)',
      );
      expect(googlebot.isBot, isTrue);
      expect(googlebot.browserName, 'Googlebot');
      expect(googlebot.browserVersion, '2.1');
      expect(googlebot.deviceType, 'Bot');
      expect(googlebot.engineName, 'Unknown');
      expect(googlebot.osName, 'Unknown');

      final curl = parseUserAgent('curl/8.4.0');
      expect(curl.isBot, isTrue);
      expect(curl.browserName, 'curl');
      expect(curl.browserVersion, '8.4.0');
      expect(curl.deviceType, 'Bot');

      final custom = parseUserAgent('MyClient/3.2');
      expect(custom.isBot, isFalse);
      expect(custom.browserName, 'MyClient');
      expect(custom.browserVersion, '3.2');
      expect(custom.deviceType, 'Unknown');

      expect(() => parseUserAgent(''), throwsFormatException);
      expect(() => parseUserAgent('   '), throwsFormatException);
    });
  });

  group('Scientific Notation Converter', () {
    test('converts decimals, scientific, engineering, and E-notation', () {
      final decimal = convertScientificNotation('1234.5');
      expect(decimal.decimal, '1234.5');
      expect(decimal.scientific, '1.2345 × 10^3');
      expect(decimal.engineering, '1.2345 × 10^3');
      expect(decimal.eNotation, '1.2345e3');
      expect(decimal.mantissa, '1.2345');
      expect(decimal.exponent, 3);

      final small = convertScientificNotation('0.00045');
      expect(small.decimal, '0.00045');
      expect(small.scientific, '4.5 × 10^-4');
      expect(small.engineering, '450 × 10^-6');
      expect(small.eNotation, '4.5e-4');
      expect(small.mantissa, '4.5');
      expect(small.exponent, -4);

      final expForm = convertScientificNotation('1.23 × 10^4');
      expect(expForm.decimal, '12300');
      expect(expForm.scientific, '1.23 × 10^4');
      expect(expForm.engineering, '12.3 × 10^3');
      expect(expForm.eNotation, '1.23e4');
      expect(expForm.mantissa, '1.23');
      expect(expForm.exponent, 4);

      final avogadro = convertScientificNotation('6.022e23');
      expect(avogadro.scientific, '6.022 × 10^23');
      expect(avogadro.engineering, '602.2 × 10^21');
      expect(avogadro.decimal.length, 24);
      expect(avogadro.decimal, startsWith('6022'));
      expect(avogadro.decimal, endsWith('0'));

      final negative = convertScientificNotation('-0.0000012');
      expect(negative.decimal, '-0.0000012');
      expect(negative.scientific, '-1.2 × 10^-6');
      expect(negative.engineering, '-1.2 × 10^-6');
      expect(negative.eNotation, '-1.2e-6');
      expect(negative.mantissa, '-1.2');
      expect(negative.exponent, -6);

      final half = convertScientificNotation('.5');
      expect(half.decimal, '0.5');
      expect(half.scientific, '5 × 10^-1');
      expect(half.engineering, '500 × 10^-3');
      expect(half.eNotation, '5e-1');
      expect(half.exponent, -1);

      final grouped = convertScientificNotation('1,234.50');
      expect(grouped.decimal, '1234.5');
      expect(grouped.scientific, '1.2345 × 10^3');
      expect(grouped.exponent, 3);

      final underscored = convertScientificNotation('12_345');
      expect(underscored.decimal, '12345');
      expect(underscored.scientific, '1.2345 × 10^4');
      expect(underscored.engineering, '12.345 × 10^3');

      final upper = convertScientificNotation('-42E+2');
      expect(upper.decimal, '-4200');
      expect(upper.scientific, '-4.2 × 10^3');
      expect(upper.engineering, '-4.2 × 10^3');
      expect(upper.eNotation, '-4.2e3');
      expect(upper.mantissa, '-4.2');
      expect(upper.exponent, 3);

      final trailingDot = convertScientificNotation('12.');
      expect(trailingDot.decimal, '12');
      expect(trailingDot.scientific, '1.2 × 10^1');

      for (final zero in ['0', '0.000', '-0.0e5', '+0']) {
        final result = convertScientificNotation(zero);
        expect(result.decimal, '0');
        expect(result.scientific, '0 × 10^0');
        expect(result.engineering, '0 × 10^0');
        expect(result.eNotation, '0e0');
        expect(result.mantissa, '0');
        expect(result.exponent, 0);
      }

      final huge = convertScientificNotation('1e1000');
      expect(huge.exponent, 1000);
      expect(huge.decimal.length, 1001);
    });

    test('rejects invalid scientific notation input', () {
      for (final invalid in [
        '',
        '   ',
        'abc',
        '12..3',
        '1e',
        '1e2.5',
        '1e1001',
        '1 × 10^',
        'NaN',
        'Infinity',
      ]) {
        expect(
          () => convertScientificNotation(invalid),
          throwsFormatException,
          reason: invalid,
        );
      }
      expect(
        () => convertScientificNotation(List.filled(2001, '1').join()),
        throwsFormatException,
      );
    });
  });

  group('Image to Base64', () {
    test('detects MIME types from magic bytes and file extensions', () {
      expect(
        detectBase64ImageMimeType(
          Uint8List.fromList([
            0x89,
            0x50,
            0x4E,
            0x47,
            0x0D,
            0x0A,
            0x1A,
            0x0A,
            ...List<int>.filled(8, 0),
          ]),
          fileName: 'photo.jpg',
        ),
        'image/png',
      );
      expect(
        detectBase64ImageMimeType(
          Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 0]),
          fileName: 'photo.png',
        ),
        'image/jpeg',
      );
      expect(
        detectBase64ImageMimeType(
          Uint8List.fromList(ascii.encode('GIF89a...')),
        ),
        'image/gif',
      );
      expect(
        detectBase64ImageMimeType(
          Uint8List.fromList([
            ...ascii.encode('RIFF'),
            0,
            0,
            0,
            0,
            ...ascii.encode('WEBP'),
            0,
          ]),
        ),
        'image/webp',
      );
      expect(
        detectBase64ImageMimeType(Uint8List.fromList([0x42, 0x4D, 0, 0])),
        'image/bmp',
      );
      expect(
        detectBase64ImageMimeType(Uint8List.fromList([0x00, 0x00, 0x01, 0x00])),
        'image/x-icon',
      );
      expect(
        detectBase64ImageMimeType(Uint8List.fromList([0x49, 0x49, 0x2A, 0x00])),
        'image/tiff',
      );
      expect(
        detectBase64ImageMimeType(
          Uint8List.fromList([
            ...List<int>.filled(4, 0),
            ...ascii.encode('ftypheic'),
            0,
          ]),
        ),
        'image/heic',
      );
      expect(
        detectBase64ImageMimeType(
          Uint8List.fromList(utf8.encode('  <svg xmlns="x"></svg>')),
        ),
        'image/svg+xml',
      );
      expect(
        detectBase64ImageMimeType(
          Uint8List.fromList(utf8.encode('<?xml version="1.0"?><svg/>')),
        ),
        'image/svg+xml',
      );
      expect(
        detectBase64ImageMimeType(
          Uint8List.fromList(ascii.encode('raw')),
          fileName: 'a.jpeg',
        ),
        'image/jpeg',
      );
      expect(
        detectBase64ImageMimeType(
          Uint8List.fromList(ascii.encode('raw')),
          fileName: 'a.svg',
        ),
        'image/svg+xml',
      );
      expect(
        detectBase64ImageMimeType(
          Uint8List.fromList(ascii.encode('raw')),
          fileName: 'a.bin',
        ),
        'application/octet-stream',
      );
      expect(
        detectBase64ImageMimeType(Uint8List(0), fileName: 'unknown.xyz'),
        'application/octet-stream',
      );
    });

    test('encodes image bytes to Base64 and data URI', () {
      final bytes = Uint8List.fromList([
        0xFF,
        0xD8,
        0xFF,
        0xE0,
        ...utf8.encode('fake-jpeg'),
      ]);
      final result = encodeImageBase64(bytes, fileName: 'sample.jpg');
      expect(result.fileName, 'sample.jpg');
      expect(result.mimeType, 'image/jpeg');
      expect(result.byteLength, bytes.length);
      expect(result.base64, base64Encode(bytes));
      expect(result.dataUri, 'data:image/jpeg;base64,${base64Encode(bytes)}');
      expect(formatImageSize(500), '500 B');
      expect(formatImageSize(2048), '2.0 KB');
      expect(formatImageSize(1024 * 1024), '1.00 MB');
      expect(
        () => encodeImageBase64(Uint8List(0), fileName: 'empty.png'),
        throwsArgumentError,
      );
    });
  });
  group('Chmod Calculator', () {
    test('parses octal and symbolic modes and formats commands', () {
      final mode = parseChmodMode('755');
      expect(mode.special, 0);
      expect(mode.owner, 7);
      expect(mode.group, 5);
      expect(mode.others, 5);
      expect(mode.octal, '755');
      expect(mode.symbolic, 'rwxr-xr-x');
      expect(mode.lsSymbolic, '-rwxr-xr-x');
      expect(mode.command, 'chmod 755 file');
      expect(mode.specialLabel, 'None');
      expect(mode.setuid, isFalse);
      expect(mode.setgid, isFalse);
      expect(mode.sticky, isFalse);
      expect(mode.report, contains('Owner: read, write, execute'));
      expect(mode.report, contains('Group: read, execute'));
      expect(mode.report, contains('Others: read, execute'));

      final leadingZero = parseChmodMode('0644');
      expect(leadingZero.octal, '644');
      expect(leadingZero.symbolic, 'rw-r--r--');

      final symbolic = parseChmodMode('rwxr-xr-x');
      expect(symbolic.octal, '755');
      expect(symbolic.symbolic, 'rwxr-xr-x');

      final lsStyle = parseChmodMode('-r-xr--r--');
      expect(lsStyle.octal, '544');
      expect(lsStyle.symbolic, 'r-xr--r--');
      expect(lsStyle.lsSymbolic, '-r-xr--r--');

      final command = parseChmodMode('chmod 600 file.txt');
      expect(command.octal, '600');
      expect(command.symbolic, 'rw-------');
      expect(command.command, 'chmod 600 file');
      expect(parseChmodMode('  chmod 755  ').octal, '755');

      final none = parseChmodMode('000');
      expect(none.octal, '000');
      expect(none.symbolic, '---------');
      expect(permissionBitsLabel(0), 'none');
      expect(permissionBitsLabel(7), 'read, write, execute');
      expect(permissionBitsLabel(5), 'read, execute');
      expect(permissionBitsLabel(4), 'read');
      expect(permissionBitsLabel(2), 'write');
      expect(permissionBitsLabel(1), 'execute');
    });

    test('handles setuid, setgid, and sticky bits and rejects bad modes', () {
      final setuid = parseChmodMode('rwsr-xr-x');
      expect(setuid.octal, '4755');
      expect(setuid.symbolic, 'rwsr-xr-x');
      expect(setuid.lsSymbolic, '-rwsr-xr-x');
      expect(setuid.setuid, isTrue);
      expect(setuid.setgid, isFalse);
      expect(setuid.sticky, isFalse);
      expect(setuid.specialLabel, 'setuid');

      final setuidNoExec = parseChmodMode('rwSr-xr-x');
      expect(setuidNoExec.octal, '4655');
      expect(setuidNoExec.symbolic, 'rwSr-xr-x');
      expect(setuidNoExec.owner, 6);
      expect(setuidNoExec.setuid, isTrue);

      final setgid = parseChmodMode('rwxr-sr-x');
      expect(setgid.octal, '2755');
      expect(setgid.symbolic, 'rwxr-sr-x');
      expect(setgid.setgid, isTrue);
      expect(setgid.specialLabel, 'setgid');

      final stickyExec = parseChmodMode('rwxrwxrwt');
      expect(stickyExec.octal, '1777');
      expect(stickyExec.symbolic, 'rwxrwxrwt');
      expect(stickyExec.sticky, isTrue);

      final stickyNoExec = parseChmodMode('rwxrwxrwT');
      expect(stickyNoExec.octal, '1776');
      expect(stickyNoExec.symbolic, 'rwxrwxrwT');
      expect(stickyNoExec.sticky, isTrue);

      final allSpecial = parseChmodMode('rwsr-sr-t');
      expect(allSpecial.octal, '7755');
      expect(allSpecial.symbolic, 'rwsr-sr-t');
      expect(allSpecial.specialLabel, 'setuid, setgid, sticky');
      expect(
        allSpecial.report,
        contains('Special bits: setuid, setgid, sticky'),
      );

      for (final invalid in [
        '',
        '   ',
        '888',
        '75',
        '9999',
        'rwxr-xr-',
        'rwxr-xr--z',
        'rwxrwxrws',
        'rwxrXr-x',
        'xrwxr-xr-x',
        'chmod',
      ]) {
        expect(
          () => parseChmodMode(invalid),
          throwsFormatException,
          reason: invalid,
        );
      }
    });
  });

  group('CSV Profiler', () {
    test('profiles column types, empties, uniques, and numeric stats', () {
      const csv =
          'name,age,score,active,joined,note\n'
          'Alice,30,9.5,true,2024-01-01,hello\n'
          'Bob,25,8.5,false,2024-02-01,\n'
          'Cara,,7.0,true,2024-03-01,hello world\n'
          'Dan,30,8.5,false,2024-04-01,hi';
      final profile = profileCsv(csv);
      expect(profile.headers, [
        'name',
        'age',
        'score',
        'active',
        'joined',
        'note',
      ]);
      expect(profile.rowCount, 4);
      expect(profile.columnCount, 6);
      expect(profile.totalCells, 24);
      expect(profile.emptyCellCount, 2);
      expect(profile.nonEmptyCellCount, 22);

      final name = profile.column('name')!;
      expect(name.type, CsvValueType.text);
      expect(name.typeLabel, 'Text');
      expect(name.nonEmptyCount, 4);
      expect(name.emptyCount, 0);
      expect(name.uniqueCount, 4);
      expect(name.mostCommonValue, 'Alice');
      expect(name.mostCommonCount, 1);
      expect(name.minLength, 3);
      expect(name.maxLength, 5);
      expect(name.averageLength, closeTo(3.75, 1e-12));
      expect(name.min, isNull);
      expect(name.isNumeric, isFalse);

      final age = profile.column('age')!;
      expect(age.type, CsvValueType.integer);
      expect(age.typeLabel, 'Integer');
      expect(age.nonEmptyCount, 3);
      expect(age.emptyCount, 1);
      expect(age.uniqueCount, 2);
      expect(age.mostCommonValue, '30');
      expect(age.mostCommonCount, 2);
      expect(age.min, 25);
      expect(age.max, 30);
      expect(age.mean, closeTo(85 / 3, 1e-12));
      expect(age.median, 30);
      expect(age.isNumeric, isTrue);

      final score = profile.column('score')!;
      expect(score.type, CsvValueType.number);
      expect(score.uniqueCount, 3);
      expect(score.mostCommonValue, '8.5');
      expect(score.mostCommonCount, 2);
      expect(score.min, 7);
      expect(score.max, 9.5);
      expect(score.mean, closeTo(8.375, 1e-12));
      expect(score.median, 8.5);

      final active = profile.column('active')!;
      expect(active.type, CsvValueType.boolean);
      expect(active.uniqueCount, 2);
      expect(active.mostCommonValue, 'true');
      expect(active.mostCommonCount, 2);
      expect(active.min, isNull);

      final joined = profile.column('joined')!;
      expect(joined.type, CsvValueType.text);
      expect(joined.uniqueCount, 4);
      expect(joined.minLength, 10);
      expect(joined.maxLength, 10);

      final note = profile.column('note')!;
      expect(note.type, CsvValueType.text);
      expect(note.nonEmptyCount, 3);
      expect(note.emptyCount, 1);
      expect(note.uniqueCount, 3);
      expect(note.mostCommonValue, 'hello');
      expect(note.minLength, 2);
      expect(note.maxLength, 11);
      expect(note.averageLength, closeTo(6, 1e-12));

      expect(formatCsvStatNumber(8), '8');
      expect(formatCsvStatNumber(8.375), '8.375');
      expect(formatCsvStatNumber(28.333333333), '28.3333');
    });

    test(
      'supports delimiters, headerless input, duplicate headers, errors',
      () {
        final noHeader = profileCsv('a,b\n1,2,3', hasHeader: false);
        expect(noHeader.headers, ['column_1', 'column_2', 'column_3']);
        expect(noHeader.rowCount, 2);
        expect(noHeader.columns[2].count, 2);
        expect(noHeader.columns[2].nonEmptyCount, 1);
        expect(noHeader.columns[2].emptyCount, 1);
        expect(noHeader.columns[2].mostCommonValue, '3');

        final duplicateHeaders = profileCsv('id,id,,\n1,2,3,4');
        expect(duplicateHeaders.headers, [
          'id',
          'id_2',
          'column_3',
          'column_4',
        ]);
        expect(duplicateHeaders.column('id_2')!.mostCommonValue, '2');

        final semicolon = profileCsv('a;b\n1;2', delimiter: ';');
        expect(semicolon.rowCount, 1);
        expect(semicolon.columnCount, 2);
        expect(semicolon.columns[0].type, CsvValueType.integer);
        expect(semicolon.columns[0].min, 1);
        expect(semicolon.column('b')!.max, 2);

        final emptyColumns = profileCsv('a,b\n1,\n2,');
        final columnB = emptyColumns.column('b')!;
        expect(columnB.type, CsvValueType.empty);
        expect(columnB.nonEmptyCount, 0);
        expect(columnB.emptyCount, 2);
        expect(columnB.uniqueCount, 0);
        expect(columnB.mostCommonValue, isNull);
        expect(columnB.minLength, isNull);
        expect(columnB.min, isNull);

        final headerOnly = profileCsv('a,b');
        expect(headerOnly.rowCount, 0);
        expect(headerOnly.columnCount, 2);
        expect(headerOnly.columns[0].type, CsvValueType.empty);
        expect(headerOnly.emptyCellCount, 0);

        expect(() => profileCsv(''), throwsFormatException);
        expect(() => profileCsv('   '), throwsFormatException);
        expect(() => profileCsv('a,b\n"unterminated'), throwsFormatException);
        expect(
          () => profileCsv('a,b\n1,2', delimiter: 'ab'),
          throwsArgumentError,
        );
      },
    );
  });

  group('Business Days Calculator', () {
    test('counts calendar, business, weekend, and holiday days', () {
      final week = calculateBusinessDays(
        DateTime.utc(2024, 1, 1),
        DateTime.utc(2024, 1, 5),
      );
      expect(week.calendarDays, 5);
      expect(week.businessDays, 5);
      expect(week.weekendDays, 0);
      expect(week.holidaysExcluded, 0);
      expect(week.report, contains('Business days: 5'));

      final span = calculateBusinessDays(
        DateTime.utc(2024, 1, 5),
        DateTime.utc(2024, 1, 8),
      );
      expect(span.calendarDays, 4);
      expect(span.businessDays, 2);
      expect(span.weekendDays, 2);
      expect(span.holidaysExcluded, 0);

      final withHolidays = calculateBusinessDays(
        DateTime.utc(2024, 1, 1),
        DateTime.utc(2024, 1, 7),
        holidays: [
          DateTime.utc(2024, 1, 1),
          DateTime.utc(2024, 1, 3),
          DateTime.utc(2024, 1, 6),
        ],
      );
      expect(withHolidays.calendarDays, 7);
      expect(withHolidays.weekendDays, 2);
      expect(withHolidays.holidaysExcluded, 2);
      expect(withHolidays.businessDays, 3);

      final sameWeekday = calculateBusinessDays(
        DateTime.utc(2024, 1, 8),
        DateTime.utc(2024, 1, 8),
      );
      expect(sameWeekday.calendarDays, 1);
      expect(sameWeekday.businessDays, 1);

      final sameSaturday = calculateBusinessDays(
        DateTime.utc(2024, 1, 6),
        DateTime.utc(2024, 1, 6),
      );
      expect(sameSaturday.calendarDays, 1);
      expect(sameSaturday.businessDays, 0);
      expect(sameSaturday.weekendDays, 1);

      expect(
        () => calculateBusinessDays(
          DateTime.utc(2024, 1, 5),
          DateTime.utc(2024, 1, 1),
        ),
        throwsArgumentError,
      );
      expect(weekdayLabel(DateTime.utc(2024, 1, 1)), 'Monday');
      expect(weekdayLabel(DateTime.utc(2024, 1, 7)), 'Sunday');
    });

    test('adds and subtracts business days with holidays', () {
      final friday = DateTime.utc(2024, 1, 5);
      expect(
        formatIsoDate(addBusinessDaysWithHolidays(friday, 1)),
        '2024-01-08',
      );
      expect(
        formatIsoDate(addBusinessDaysWithHolidays(friday, 5)),
        '2024-01-12',
      );
      expect(
        formatIsoDate(
          addBusinessDaysWithHolidays(
            friday,
            1,
            holidays: [DateTime.utc(2024, 1, 8)],
          ),
        ),
        '2024-01-09',
      );
      expect(
        formatIsoDate(
          addBusinessDaysWithHolidays(
            friday,
            5,
            holidays: [DateTime.utc(2024, 1, 8)],
          ),
        ),
        '2024-01-15',
      );

      final monday = DateTime.utc(2024, 1, 8);
      expect(
        formatIsoDate(addBusinessDaysWithHolidays(monday, -1)),
        '2024-01-05',
      );
      expect(
        formatIsoDate(addBusinessDaysWithHolidays(monday, -5)),
        '2024-01-01',
      );
      expect(
        formatIsoDate(
          addBusinessDaysWithHolidays(
            monday,
            -1,
            holidays: [DateTime.utc(2024, 1, 5)],
          ),
        ),
        '2024-01-04',
      );

      final saturday = DateTime.utc(2024, 1, 6);
      expect(
        formatIsoDate(addBusinessDaysWithHolidays(saturday, 1)),
        '2024-01-08',
      );
      expect(
        formatIsoDate(
          addBusinessDaysWithHolidays(
            saturday,
            1,
            holidays: [DateTime.utc(2024, 1, 8)],
          ),
        ),
        '2024-01-09',
      );
      expect(
        formatIsoDate(addBusinessDaysWithHolidays(DateTime.utc(2024, 1, 7), 0)),
        '2024-01-07',
      );

      expect(
        () => addBusinessDaysWithHolidays(DateTime.utc(2024, 1, 1), 100001),
        throwsArgumentError,
      );
      expect(
        () => addBusinessDaysWithHolidays(DateTime.utc(2024, 1, 1), -100001),
        throwsArgumentError,
      );
    });

    test('parses and validates holiday date lists', () {
      expect(parseHolidayDates('   '), isEmpty);
      expect(parseHolidayDates('2024-12-25, 2025-01-01\n2024-12-25'), [
        DateTime.utc(2024, 12, 25),
        DateTime.utc(2025, 1, 1),
      ]);
      expect(parseHolidayDates('2024-12-25;2025-01-01'), [
        DateTime.utc(2024, 12, 25),
        DateTime.utc(2025, 1, 1),
      ]);
      expect(() => parseHolidayDates('2024-13-01'), throwsFormatException);
      expect(() => parseHolidayDates('2024-12-25, bad'), throwsFormatException);
    });
  });
  group('OAuth PKCE Generator', () {
    test('computes RFC 7636 S256 and plain code challenges', () {
      const verifier = 'dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk';
      expect(verifier.length, 43);
      final challenge = pkceChallengeFor(verifier);
      expect(challenge, 'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM');
      expect(challenge.length, 43);
      expect(challenge.contains('='), isFalse);
      expect(pkceChallengeFor(verifier, method: 'plain'), verifier);
      expect(() => pkceChallengeFor('too-short'), throwsArgumentError);
      expect(
        () => pkceChallengeFor('${List.filled(42, 'a').join()}!'),
        throwsArgumentError,
      );
      expect(
        () => pkceChallengeFor(verifier, method: 'S128'),
        throwsArgumentError,
      );
    });

    test('generates verifiers, state values, and pairs with validation', () {
      final verifier = generateCodeVerifier(
        length: 64,
        random: math.Random(42),
      );
      expect(verifier.length, 64);
      expect(RegExp(r'^[A-Za-z0-9\-._~]+$').hasMatch(verifier), isTrue);
      expect(
        generateCodeVerifier(length: 64, random: math.Random(42)),
        verifier,
      );

      final pair = generatePkce(verifierLength: 64, random: math.Random(7));
      expect(pair.verifier.length, 64);
      expect(pair.challenge, pkceChallengeFor(pair.verifier));
      expect(pair.method, 'S256');
      expect(pair.challenge.length, 43);
      expect(pair.state.length, 43);
      expect(RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(pair.state), isTrue);
      expect(pair.report, contains('Code verifier: ${pair.verifier}'));
      expect(pair.report, contains('Challenge method: S256'));

      final plain = generatePkce(
        verifierLength: 43,
        method: 'plain',
        random: math.Random(9),
      );
      expect(plain.method, 'plain');
      expect(plain.challenge, plain.verifier);
      expect(plain.verifier.length, 43);

      final state = generatePkceState(byteLength: 32);
      expect(state.length, 43);
      expect(RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(state), isTrue);

      expect(() => generateCodeVerifier(length: 42), throwsArgumentError);
      expect(() => generateCodeVerifier(length: 129), throwsArgumentError);
      expect(() => generatePkce(verifierLength: 42), throwsArgumentError);
      expect(() => generatePkce(method: 'S128'), throwsArgumentError);
      expect(() => generatePkceState(byteLength: 8), throwsArgumentError);
      expect(() => generatePkceState(byteLength: 129), throwsArgumentError);
    });
  });

  group('CSS Unit Converter', () {
    test('converts CSS units with root and parent font sizes', () {
      final base = convertCssLength(16, unit: 'px');
      expect(base.px, 16);
      expect(base.rem, 1);
      expect(base.em, 1);
      expect(base.percent, 100);
      expect(base.pt, 12);
      expect(base.pc, 1);
      expect(base.inches, closeTo(16 / 96, 1e-12));
      expect(base.cm, closeTo(16 * 2.54 / 96, 1e-12));
      expect(base.mm, closeTo(16 * 25.4 / 96, 1e-12));
      expect(base.formattedValueIn('px'), '16px');
      expect(base.formattedValueIn('pt'), '12pt');
      expect(base.formattedValueIn('rem'), '1rem');
      expect(base.formattedValueIn('%'), '100%');
      expect(base.report, contains('16px ='));
      expect(base.report, contains('pt: 12pt'));

      expect(formatCssNumber(1.333333), '1.3333');
      expect(formatCssNumber(2.0), '2');
      expect(formatCssNumber(-1.5), '-1.5');
      expect(formatCssNumber(0), '0');
      expect(formatCssNumber(-0.00001), '0');

      expect(convertCssLength(1, unit: 'rem').px, 16);
      expect(convertCssLength(1, unit: 'em', parentFontSize: 20).px, 20);
      expect(convertCssLength(50, unit: '%', parentFontSize: 20).px, 10);
      expect(convertCssLength(12, unit: 'pt').px, 16);
      expect(convertCssLength(1, unit: 'pc').px, 16);
      expect(convertCssLength(1, unit: 'in').px, 96);
      expect(convertCssLength(2.54, unit: 'cm').px, closeTo(96, 1e-9));
      expect(convertCssLength(25.4, unit: 'mm').px, closeTo(96, 1e-9));

      final scaled = convertCssLength(
        2,
        unit: 'rem',
        rootFontSize: 20,
        parentFontSize: 10,
      );
      expect(scaled.px, 40);
      expect(scaled.rem, 2);
      expect(scaled.em, 4);
      expect(scaled.percent, 400);
      expect(scaled.pt, 30);
      expect(scaled.pc, 2.5);
      expect(scaled.inches, closeTo(40 / 96, 1e-12));
      expect(scaled.cm, closeTo(40 * 2.54 / 96, 1e-12));
      expect(scaled.mm, closeTo(40 * 25.4 / 96, 1e-12));
      expect(scaled.valueIn('mm'), closeTo(40 * 25.4 / 96, 1e-12));
    });

    test('rejects invalid CSS values and units', () {
      expect(
        () => convertCssLength(double.nan, unit: 'px'),
        throwsArgumentError,
      );
      expect(
        () => convertCssLength(double.infinity, unit: 'px'),
        throwsArgumentError,
      );
      expect(() => convertCssLength(1, unit: 'vh'), throwsArgumentError);
      expect(
        () => convertCssLength(1, unit: 'px', rootFontSize: 0),
        throwsArgumentError,
      );
      expect(
        () => convertCssLength(1, unit: 'px', rootFontSize: -1),
        throwsArgumentError,
      );
      expect(
        () => convertCssLength(1, unit: 'px', parentFontSize: 0),
        throwsArgumentError,
      );
      expect(
        () => convertCssLength(1, unit: 'px', parentFontSize: double.nan),
        throwsArgumentError,
      );

      final zero = convertCssLength(0, unit: 'px');
      expect(zero.px, 0);
      expect(zero.formattedValueIn('pt'), '0pt');
      expect(() => zero.valueIn('vh'), throwsArgumentError);
    });
  });

  group('Bionic Reading Converter', () {
    test('bolds leading fixation letters in Markdown and HTML', () {
      expect(bionicFixationLength(0), 0);
      expect(bionicFixationLength(1), 1);
      expect(bionicFixationLength(3), 1);
      expect(bionicFixationLength(4), 2);
      expect(bionicFixationLength(6), 2);
      expect(bionicFixationLength(7), 3);
      expect(bionicFixationLength(9), 3);
      expect(bionicFixationLength(10), 4);
      expect(bionicFixationLength(12), 4);
      expect(bionicFixationLength(13), 5);
      expect(bionicFixationLength(25), 5);

      expect(toBionicReading('Hello world!'), '**He**llo **wo**rld!');
      expect(
        toBionicReading('A cat sat.\nReadability matters.'),
        '**A** **c**at **s**at.\n**Read**ability **mat**ters.',
      );
      expect(toBionicReading("don't well-known"), "**do**n't **well**-known");
      expect(
        toBionicReading('Hello & <world>', format: BionicOutputFormat.html),
        '<b>He</b>llo &amp; &lt;<b>wo</b>rld&gt;',
      );
      expect(
        toBionicReading("don't", format: BionicOutputFormat.html),
        '<b>do</b>n&#39;t',
      );
      expect(toBionicReading(''), '');
      expect(toBionicReading('   \n  '), '   \n  ');
      expect(BionicOutputFormat.markdown.label, 'Markdown');
      expect(BionicOutputFormat.html.label, 'HTML');
    });
  });

  group('Base64 to Image', () {
    test('decodes raw Base64 and data URIs with MIME detection', () {
      final pngBytes = Uint8List.fromList([
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
        1,
        2,
        3,
        0xFB,
        0xFE,
      ]);
      final encoded = base64Encode(pngBytes);
      final raw = decodeBase64Image(encoded);
      expect(raw.mimeType, 'image/png');
      expect(raw.extension, 'png');
      expect(raw.byteLength, pngBytes.length);
      expect(raw.bytes, pngBytes);

      final uri = decodeBase64Image('data:image/png;base64,$encoded');
      expect(uri.mimeType, 'image/png');
      expect(uri.bytes, pngBytes);

      final spaced = decodeBase64Image(
        '  ${encoded.substring(0, 8)}\n ${encoded.substring(8)}  ',
      );
      expect(spaced.bytes, pngBytes);

      final urlSafeEncoded = base64Url.encode(pngBytes).replaceAll('=', '');
      final urlSafe = decodeBase64Image(urlSafeEncoded);
      expect(urlSafe.bytes, pngBytes);

      final jpegBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 0]);
      final jpeg = decodeBase64Image(base64Encode(jpegBytes));
      expect(jpeg.mimeType, 'image/jpeg');
      expect(jpeg.extension, 'jpg');

      final svgBytes = utf8.encode(
        '<svg xmlns="http://www.w3.org/2000/svg"></svg>',
      );
      final svg = decodeBase64Image(
        'data:image/svg+xml;base64,${base64Encode(svgBytes)}',
      );
      expect(svg.mimeType, 'image/svg+xml');
      expect(svg.extension, 'svg');
      expect(svg.byteLength, svgBytes.length);

      expect(imageExtensionForMimeType('image/jpeg'), 'jpg');
      expect(imageExtensionForMimeType('image/gif'), 'gif');
      expect(imageExtensionForMimeType('image/webp'), 'webp');
      expect(imageExtensionForMimeType('image/x-icon'), 'ico');
      expect(imageExtensionForMimeType('image/tiff'), 'tiff');
      expect(imageExtensionForMimeType('image/heic'), 'heic');
      expect(imageExtensionForMimeType('application/octet-stream'), 'bin');
    });

    test('rejects invalid Base64 and non-image data', () {
      for (final invalid in [
        '',
        '   ',
        'not base64!',
        'A',
        'data:image/png;base64',
        'data:image/png,abc',
        'data:image/png;base64,',
        'data:image/png;base64,!!!!',
        'data:image/png;base64,aGVsbG8=',
        'data:text/plain;base64,aGVsbG8=',
        base64Encode(utf8.encode('hello')),
        base64Encode(const [0]),
      ]) {
        expect(
          () => decodeBase64Image(invalid),
          throwsFormatException,
          reason: invalid,
        );
      }
    });
  });
  group('Gitignore Generator', () {
    test('combines templates and deduplicates shared patterns', () {
      final output = generateGitignore(['flutter', 'ide']);
      expect(output, contains('# Flutter / Dart'));
      expect(output, contains('.dart_tool/'));
      expect(output, contains('# IDEs and editors'));
      expect(output, contains('.vscode/'));
      expect(output, endsWith('\n'));
      expect(output, isNot(contains('.DS_Store')));
      final lines = output
          .split('\n')
          .where((line) => line.isNotEmpty)
          .toList();
      expect(lines.where((line) => line == '.idea/').length, 1);

      final combined = generateGitignore(['flutter', 'ios']);
      final combinedLines = combined
          .split('\n')
          .where((line) => line == 'build/')
          .toList();
      expect(combinedLines.length, 1);
      expect(combined, contains('# iOS / macOS'));

      final reversed = generateGitignore(['ide', 'flutter']);
      expect(
        reversed.indexOf('# Flutter / Dart') <
            reversed.indexOf('# IDEs and editors'),
        isTrue,
      );
      expect(generateGitignore([]), '');
      expect(
        generateGitignore([
          'flutter',
          'flutter',
        ]).split('\n').where((line) => line == '.dart_tool/').length,
        1,
      );
      expect(
        gitignoreTemplates.map((template) => template.id).toSet().length,
        gitignoreTemplates.length,
      );
    });

    test(
      'appends custom patterns, skips duplicates, validates template ids',
      () {
        final output = generateGitignore([
          'node',
        ], extraPatterns: '*.log\n  secrets/  \n# note\nbuild/\n\n.env\n');
        expect(output, contains('# Custom'));
        expect(output, contains('*.log'));
        expect(output, contains('secrets/'));
        expect(output, contains('# note'));
        expect(output, contains('build/'));
        expect(output.split('\n').where((line) => line == '.env').length, 1);

        expect(
          generateGitignore([], extraPatterns: '*.tmp'),
          '# Custom\n*.tmp\n',
        );
        expect(generateGitignore(['go', 'rust']), contains('target/'));
        expect(generateGitignore([], extraPatterns: '   \n '), '');
        expect(() => generateGitignore(['unknown']), throwsArgumentError);
      },
    );
  });

  group('Aspect Ratio Calculator', () {
    test('simplifies dimensions and formats ratios', () {
      final wide = normalizeAspectRatio(1920, 1080);
      expect(wide.width, 16);
      expect(wide.height, 9);
      expect(wide.decimal, closeTo(16 / 9, 1e-12));
      expect(wide.label, '16:9');
      expect(normalizeAspectRatio(800, 600).label, '4:3');
      expect(normalizeAspectRatio(1000, 1000).label, '1:1');
      expect(normalizeAspectRatio(2560, 1080).label, '64:27');
      expect(normalizeAspectRatio(1200, 800).label, '3:2');
      final decimal = normalizeAspectRatio(1.85, 1);
      expect(decimal.label, '1.85:1');
      expect(decimal.decimal, 1.85);

      expect(formatAspectNumber(2.0), '2');
      expect(formatAspectNumber(1.777777), '1.7778');
      expect(formatAspectNumber(0.75), '0.75');
      expect(formatAspectNumber(2.39), '2.39');
      expect(formatAspectNumber(0), '0');
      expect(formatAspectNumber(-0.00001), '0');
    });

    test('computes missing dimensions and validates input', () {
      expect(aspectHeightForWidth(1920, 16, 9), 1080);
      expect(aspectWidthForHeight(1080, 16, 9), 1920);
      expect(aspectHeightForWidth(1080, 9, 16), 1920);
      expect(aspectWidthForHeight(1920, 9, 16), 1080);
      expect(aspectHeightForWidth(100, 1.85, 1), closeTo(54.054054, 1e-6));
      expect(aspectWidthForHeight(54.054054, 1.85, 1), closeTo(100, 1e-5));

      expect(() => normalizeAspectRatio(0, 10), throwsArgumentError);
      expect(() => normalizeAspectRatio(10, 0), throwsArgumentError);
      expect(() => normalizeAspectRatio(-1, 10), throwsArgumentError);
      expect(() => normalizeAspectRatio(double.nan, 10), throwsArgumentError);
      expect(() => aspectHeightForWidth(0, 16, 9), throwsArgumentError);
      expect(() => aspectHeightForWidth(100, 0, 9), throwsArgumentError);
      expect(() => aspectHeightForWidth(100, 16, 0), throwsArgumentError);
      expect(() => aspectWidthForHeight(-1, 16, 9), throwsArgumentError);
      expect(() => aspectWidthForHeight(100, 16, -9), throwsArgumentError);
      expect(
        () => aspectWidthForHeight(100, double.infinity, 9),
        throwsArgumentError,
      );
    });
  });

  group('Color Mixer', () {
    test('mixes colors by weight and builds tints and shades', () {
      final gray = mixColors(
        const ColorValue(0, 0, 0),
        const ColorValue(255, 255, 255),
      );
      expect(gray.color.r, 128);
      expect(gray.color.g, 128);
      expect(gray.color.b, 128);
      expect(gray.hex, '#808080');
      expect(gray.rgb, 'rgb(128, 128, 128)');
      expect(gray.hsl, 'hsl(0, 0%, 50%)');

      const red = ColorValue(255, 0, 0);
      const blue = ColorValue(0, 0, 255);
      expect(mixColors(red, blue, weight: 0).hex, '#FF0000');
      expect(mixColors(red, blue, weight: 1).hex, '#0000FF');
      final quarter = mixColors(red, blue, weight: 0.25);
      expect(quarter.color.r, 191);
      expect(quarter.color.g, 0);
      expect(quarter.color.b, 64);
      expect(quarter.hex, '#BF0040');
      expect(quarter.rgb, 'rgb(191, 0, 64)');

      final pureRed = mixColors(red, red);
      expect(pureRed.tints, hasLength(4));
      expect(pureRed.shades, hasLength(4));
      expect(pureRed.tints.first.r, 255);
      expect(pureRed.tints.first.g, 51);
      expect(pureRed.tints.first.b, 51);
      expect(pureRed.tints.last.g, 204);
      expect(pureRed.shades.first.r, 204);
      expect(pureRed.shades.last.r, 51);
      expect(pureRed.report, contains('Mixed hex: #FF0000'));
      expect(pureRed.report, contains('Tints: #FF3333'));

      expect(() => mixColors(red, red, weight: -0.1), throwsArgumentError);
      expect(() => mixColors(red, red, weight: 1.1), throwsArgumentError);
      expect(
        () => mixColors(red, red, weight: double.nan),
        throwsArgumentError,
      );
    });
  });

  group('Rail Fence Cipher', () {
    test('encrypts and decrypts standard rail fence patterns', () {
      expect(railFenceEncrypt('HELLO WORLD', rails: 3), 'HOLEL WRDLO');
      expect(railFenceDecrypt('HOLEL WRDLO', rails: 3), 'HELLO WORLD');
      expect(railFenceEncrypt('HELLO', rails: 2), 'HLOEL');
      expect(railFenceDecrypt('HLOEL', rails: 2), 'HELLO');
      expect(railFenceEncrypt('ABC', rails: 2), 'ACB');
      expect(railFenceDecrypt('ACB', rails: 2), 'ABC');
      expect(railFenceEncrypt('AB', rails: 5), 'AB');
      expect(railFenceDecrypt('AB', rails: 5), 'AB');
      expect(railFenceEncrypt('', rails: 3), '');
      expect(railFenceDecrypt('', rails: 3), '');
      expect(railFenceEncrypt('123 !?', rails: 4), '123 !?');
      expect(railFenceDecrypt('123 !?', rails: 4), '123 !?');
      expect(railFenceEncrypt('A1B2C', rails: 2), 'A1C2B');
      expect(railFenceDecrypt('A1C2B', rails: 2), 'A1B2C');

      const mixed = 'Attack at Dawn! 42';
      final encrypted = railFenceEncrypt(mixed, rails: 4);
      expect(encrypted.length, mixed.length);
      for (var index = 0; index < mixed.length; index++) {
        if (!RegExp(r'[A-Za-z]').hasMatch(mixed[index])) {
          expect(encrypted[index], mixed[index]);
        }
      }
      expect(railFenceDecrypt(encrypted, rails: 4), mixed);

      const unicode = 'Café 123';
      final encryptedUnicode = railFenceEncrypt(unicode, rails: 2);
      expect(encryptedUnicode, 'Cfaé 123');
      expect(railFenceDecrypt(encryptedUnicode, rails: 2), unicode);
    });

    test('rejects invalid rail counts', () {
      for (final rails in [1, 0, -1, 101]) {
        expect(
          () => railFenceEncrypt('HELLO', rails: rails),
          throwsArgumentError,
          reason: 'encrypt $rails',
        );
        expect(
          () => railFenceDecrypt('HELLO', rails: rails),
          throwsArgumentError,
          reason: 'decrypt $rails',
        );
      }
    });
  });
  group('Plist ↔ JSON', () {
    const samplePlist = '''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<!-- build settings -->
<dict>
  <key>CFBundleName</key>
  <string>My &amp; App</string>
  <key>Version</key>
  <integer>42</integer>
  <key>Ratio</key>
  <real>1.5</real>
  <key>Enabled</key>
  <true/>
  <key>Disabled</key>
  <false/>
  <key>EmptyString</key>
  <string/>
  <key>Escaped</key>
  <string>&lt;tag&gt; &#65;&#x42;</string>
  <key>Items</key>
  <array>
    <string>A</string>
    <dict>
      <key>nested</key>
      <string>value</string>
    </dict>
  </array>
  <key>Empty</key>
  <array/>
  <key>Blob</key>
  <data>
    SGVsbG8=
  </data>
  <key>Created</key>
  <date>2024-01-02T03:04:05Z</date>
</dict>
</plist>''';

    test('parses plist XML into JSON-compatible values', () {
      final parsed = parsePlist(samplePlist) as Map;
      expect(parsed['CFBundleName'], 'My & App');
      expect(parsed['Version'], 42);
      expect(parsed['Ratio'], 1.5);
      expect(parsed['Enabled'], true);
      expect(parsed['Disabled'], false);
      expect(parsed['EmptyString'], '');
      expect(parsed['Escaped'], '<tag> AB');
      expect(parsed['Items'], [
        'A',
        {'nested': 'value'},
      ]);
      expect(parsed['Empty'], isEmpty);
      expect(parsed['Blob'], 'SGVsbG8=');
      expect(utf8.decode(base64Decode(parsed['Blob'] as String)), 'Hello');
      expect(parsed['Created'], '2024-01-02T03:04:05Z');

      final jsonText = plistToJsonText(samplePlist);
      expect(jsonText, contains('"CFBundleName": "My & App"'));
      expect(jsonDecode(jsonText), parsed);
    });

    test('converts JSON to plist XML and round-trips', () {
      const json =
          '{"name":"Ada & Bob","count":3,"ratio":1.5,"active":true,'
          '"disabled":false,"tags":["x","y"],"nested":{"ok":false},'
          '"empty":[],"emptyDict":{}}';
      final xml = jsonToPlistText(json);
      expect(xml, startsWith('<?xml version="1.0" encoding="UTF-8"?>\n'));
      expect(xml, contains('<!DOCTYPE plist PUBLIC'));
      expect(xml, contains('<plist version="1.0">'));
      expect(xml, contains('<key>name</key>'));
      expect(xml, contains('<string>Ada &amp; Bob</string>'));
      expect(xml, contains('<integer>3</integer>'));
      expect(xml, contains('<real>1.5</real>'));
      expect(xml, contains('<true/>'));
      expect(xml, contains('<false/>'));
      expect(xml, contains('<array/>'));
      expect(xml, contains('<dict/>'));
      expect(xml, endsWith('</plist>\n'));
      expect(parsePlist(xml), jsonDecode(json));

      final arrayXml = toPlistXml(['a', 1, true]);
      expect(parsePlist(arrayXml), ['a', 1, true]);

      expect(() => toPlistXml(null), throwsFormatException);
      expect(() => toPlistXml({1: 'x'}), throwsFormatException);
      expect(() => toPlistXml(Object()), throwsFormatException);
      expect(() => toPlistXml(double.nan), throwsFormatException);
      expect(() => jsonToPlistText('{bad'), throwsFormatException);
    });

    test('rejects malformed plist XML', () {
      const invalid = [
        '',
        '<foo/>',
        '<plist></plist>',
        '<plist><string>a</string><string>b</string></plist>',
        '<plist><dict><key>a</key></dict></plist>',
        '<plist><dict><string>x</string></dict></plist>',
        '<plist><dict><key>a</key><key>b</key></dict></plist>',
        '<plist><string><foo/></string></plist>',
        '<plist><integer>abc</integer></plist>',
        '<plist><real>NaN</real></plist>',
        '<plist><data>!!!!</data></plist>',
        '<plist><unknown/></plist>',
        '<plist><dict><key>a</key><string>x</dict></plist>',
        '<plist><dict><key>a</key><string>x</string></dict>',
        '<plist><string>unterminated',
      ];
      for (final xml in invalid) {
        expect(() => parsePlist(xml), throwsFormatException, reason: xml);
      }
    });
  });

  group('Download Time Calculator', () {
    test('converts units and calculates transfer time labels', () {
      expect(fileSizeToBytes(1, 'B'), 1);
      expect(fileSizeToBytes(1, 'KB'), 1024);
      expect(fileSizeToBytes(1, 'MB'), 1048576);
      expect(fileSizeToBytes(1, 'GB'), 1073741824);
      expect(fileSizeToBytes(1, 'TB'), 1099511627776);
      expect(fileSizeToBytes(0, 'GB'), 0);

      expect(transferSpeedToBitsPerSecond(1, 'bps'), 1);
      expect(transferSpeedToBitsPerSecond(1, 'Kbps'), 1000);
      expect(transferSpeedToBitsPerSecond(1, 'Mbps'), 1000000);
      expect(transferSpeedToBitsPerSecond(1, 'Gbps'), 1000000000);
      expect(transferSpeedToBitsPerSecond(1, 'B/s'), 8);
      expect(transferSpeedToBitsPerSecond(1, 'KB/s'), 8192);
      expect(transferSpeedToBitsPerSecond(1, 'MB/s'), 8388608);

      final minute = calculateTransferTime(
        fileSize: 1,
        sizeUnit: 'MB',
        speed: 8,
        speedUnit: 'Mbps',
      );
      expect(minute.sizeBytes, 1048576);
      expect(minute.speedBitsPerSecond, 8000000);
      expect(minute.seconds, closeTo(1.048576, 1e-12));
      expect(minute.timeLabel, '1.05 sec');
      expect(minute.report, contains('Estimated time: 1.05 sec'));

      final gb = calculateTransferTime(
        fileSize: 1,
        sizeUnit: 'GB',
        speed: 100,
        speedUnit: 'Mbps',
      );
      expect(gb.seconds, closeTo(85.89934592, 1e-9));
      expect(gb.timeLabel, '1m 26s');

      final bytesPerSec = calculateTransferTime(
        fileSize: 1,
        sizeUnit: 'GB',
        speed: 100,
        speedUnit: 'MB/s',
      );
      expect(bytesPerSec.seconds, closeTo(10.24, 1e-12));
      expect(bytesPerSec.timeLabel, '10.24 sec');

      final tb = calculateTransferTime(
        fileSize: 1,
        sizeUnit: 'TB',
        speed: 1,
        speedUnit: 'Gbps',
      );
      expect(tb.timeLabel, '2h 26m 36s');

      final zero = calculateTransferTime(
        fileSize: 0,
        sizeUnit: 'GB',
        speed: 1,
        speedUnit: 'Mbps',
      );
      expect(zero.seconds, 0);
      expect(zero.timeLabel, '0 sec');

      expect(formatTransferDuration(0), '0 sec');
      expect(formatTransferDuration(0.0005), '< 1 ms');
      expect(formatTransferDuration(0.0123), '12.3 ms');
      expect(formatTransferDuration(5.5), '5.5 sec');
      expect(formatTransferDuration(12.5), '12.5 sec');
      expect(formatTransferDuration(60), '1m');
      expect(formatTransferDuration(90), '1m 30s');
      expect(formatTransferDuration(3600), '1h');
      expect(formatTransferDuration(3661), '1h 1m 1s');
      expect(formatTransferDuration(90061), '1d 1h 1m 1s');
    });

    test('rejects invalid sizes, speeds, units, and durations', () {
      expect(() => fileSizeToBytes(-1, 'MB'), throwsArgumentError);
      expect(() => fileSizeToBytes(double.nan, 'MB'), throwsArgumentError);
      expect(() => fileSizeToBytes(1, 'PB'), throwsArgumentError);
      expect(
        () => transferSpeedToBitsPerSecond(0, 'Mbps'),
        throwsArgumentError,
      );
      expect(
        () => transferSpeedToBitsPerSecond(-1, 'Mbps'),
        throwsArgumentError,
      );
      expect(
        () => transferSpeedToBitsPerSecond(double.nan, 'Mbps'),
        throwsArgumentError,
      );
      expect(
        () => transferSpeedToBitsPerSecond(1, 'Tbps'),
        throwsArgumentError,
      );
      expect(
        () => calculateTransferTime(
          fileSize: 1,
          sizeUnit: 'PB',
          speed: 1,
          speedUnit: 'Mbps',
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateTransferTime(
          fileSize: 1,
          sizeUnit: 'MB',
          speed: 0,
          speedUnit: 'Mbps',
        ),
        throwsArgumentError,
      );
      expect(() => formatTransferDuration(-1), throwsArgumentError);
      expect(() => formatTransferDuration(double.nan), throwsArgumentError);
    });
  });

  group('Image Metadata Remover', () {
    test('strips EXIF metadata and preserves image dimensions', () {
      final source = img.Image(width: 4, height: 3);
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 4; x++) {
          source.setPixelRgb(x, y, 12, 34, 56);
        }
      }
      source.exif.imageIfd[0x010F] = 'TestCam';
      source.exif.imageIfd[0x0110] = 'TestModel';
      final withMetadata = Uint8List.fromList(
        img.encodeJpg(source, quality: 100),
      );
      final entries = parseImageMetadata(withMetadata);
      expect(
        entries.any(
          (entry) => entry.label == 'Camera make' && entry.value == 'TestCam',
        ),
        isTrue,
      );

      final strippedJpeg = ImageMetadataRemover.stripBytes(
        withMetadata,
        outputFormat: 'jpg',
        jpegQuality: 95,
      );
      expect(parseImageMetadata(strippedJpeg), isEmpty);
      final decodedJpeg = img.decodeImage(strippedJpeg);
      expect(decodedJpeg, isNotNull);
      expect(decodedJpeg!.width, 4);
      expect(decodedJpeg.height, 3);

      final strippedPng = ImageMetadataRemover.stripBytes(
        withMetadata,
        outputFormat: 'png',
      );
      expect(parseImageMetadata(strippedPng), isEmpty);
      final decodedPng = img.decodeImage(strippedPng);
      expect(decodedPng, isNotNull);
      expect(decodedPng!.width, 4);
      expect(decodedPng.height, 3);

      expect(
        ImageMetadataRemover.stripBytes(
          withMetadata,
          outputFormat: 'JPEG',
          jpegQuality: 1,
        ),
        isNotEmpty,
      );
      expect(
        ImageMetadataRemover.stripBytes(withMetadata, outputFormat: 'PNG'),
        isNotEmpty,
      );

      expect(
        () => ImageMetadataRemover.stripBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () =>
            ImageMetadataRemover.stripBytes(withMetadata, outputFormat: 'bmp'),
        throwsArgumentError,
      );
      expect(
        () => ImageMetadataRemover.stripBytes(withMetadata, jpegQuality: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageMetadataRemover.stripBytes(withMetadata, jpegQuality: 101),
        throwsArgumentError,
      );
    });
  });

  group('CSV Deduplicator', () {
    test('removes duplicate rows and preserves header and quoting', () {
      const csv =
          'name,city,note\n'
          'Alice,Paris,first\n'
          'Bob,London,"likes, tea"\n'
          'Alice,Paris,first\n'
          'Cara,Paris,first\n'
          'Bob,London,"likes, tea"\n';
      final result = deduplicateCsv(csv);
      expect(result.header, ['name', 'city', 'note']);
      expect(result.inputRowCount, 5);
      expect(result.outputRowCount, 3);
      expect(result.duplicateRowCount, 2);
      expect(result.rows[0], ['Alice', 'Paris', 'first']);
      expect(result.rows[1], ['Bob', 'London', 'likes, tea']);
      expect(result.rows[2], ['Cara', 'Paris', 'first']);
      expect(
        result.csv,
        'name,city,note\n'
        'Alice,Paris,first\n'
        'Bob,London,"likes, tea"\n'
        'Cara,Paris,first',
      );
      expect(result.report, contains('Duplicates removed: 2'));
      expect(parseCsvRows(result.csv), [result.header!, ...result.rows]);
    });

    test('supports headerless input, delimiters, case, and trim options', () {
      final noHeader = deduplicateCsv('a,b\n1,2\n1,2\n3,4', hasHeader: false);
      expect(noHeader.header, isNull);
      expect(noHeader.inputRowCount, 4);
      expect(noHeader.outputRowCount, 3);
      expect(noHeader.rows, [
        ['a', 'b'],
        ['1', '2'],
        ['3', '4'],
      ]);
      expect(noHeader.csv, 'a,b\n1,2\n3,4');

      const mixed =
          ' Name , City \n'
          ' Alice , Paris \n'
          'alice,paris\n'
          'ALICE,PARIS\n'
          'Bob,Rome\n';
      final trimmed = deduplicateCsv(mixed, ignoreCase: true, trimFields: true);
      expect(trimmed.header, ['Name', 'City']);
      expect(trimmed.inputRowCount, 4);
      expect(trimmed.outputRowCount, 2);
      expect(trimmed.duplicateRowCount, 2);
      expect(trimmed.rows, [
        ['Alice', 'Paris'],
        ['Bob', 'Rome'],
      ]);
      expect(trimmed.csv, 'Name,City\nAlice,Paris\nBob,Rome');

      final semicolon = deduplicateCsv('a;b\n1;2\n1;2\n3;4', delimiter: ';');
      expect(semicolon.csv, 'a;b\n1;2\n3;4');

      const multiline =
          'id,text\n'
          '1,"line1\nline2"\n'
          '1,"line1\nline2"\n'
          '2,"say ""hi"""\n';
      final multilineResult = deduplicateCsv(multiline);
      expect(multilineResult.outputRowCount, 2);
      expect(multilineResult.csv, 'id,text\n1,"line1\nline2"\n2,"say ""hi"""');
      expect(parseCsvRows(multilineResult.csv), [
        ['id', 'text'],
        ['1', 'line1\nline2'],
        ['2', 'say "hi"'],
      ]);

      final headerOnly = deduplicateCsv('a,b');
      expect(headerOnly.inputRowCount, 0);
      expect(headerOnly.outputRowCount, 0);
      expect(headerOnly.csv, 'a,b');

      expect(
        encodeCsvRows([
          ['a', 'b,c'],
          ['d"e', 'f'],
        ]),
        'a,"b,c"\n"d""e",f',
      );
    });

    test('rejects empty and malformed CSV input', () {
      expect(() => deduplicateCsv(''), throwsFormatException);
      expect(() => deduplicateCsv('   '), throwsFormatException);
      expect(() => deduplicateCsv('a,b\n"unterminated'), throwsFormatException);
      expect(
        () => deduplicateCsv('a,b\n1,2', delimiter: 'ab'),
        throwsArgumentError,
      );
      expect(
        () => encodeCsvRows([
          ['a'],
        ], delimiter: ''),
        throwsArgumentError,
      );
    });
  });

  group('Text Redactor', () {
    test('redacts emails, URLs, IPv4s, phones, cards, and UUIDs', () {
      const input =
          'Email ADA@example.com, visit https://example.com/a?b=1. '
          'or www.example.org, server 192.168.1.10 (bad 999.1.1.1), '
          'call +1 (555) 123-4567 or (555) 987-6543 or 555-321-9876, '
          'card 4111 1111 1111 1111 and bad card 4111 1111 1111 1112, '
          'id 123e4567-e89b-12d3-a456-426614174000.';
      final result = redactText(input);
      expect(result.countFor(TextRedactionCategory.email), 1);
      expect(result.countFor(TextRedactionCategory.url), 2);
      expect(result.countFor(TextRedactionCategory.ipv4), 1);
      expect(result.countFor(TextRedactionCategory.phone), 3);
      expect(result.countFor(TextRedactionCategory.creditCard), 1);
      expect(result.countFor(TextRedactionCategory.uuid), 1);
      expect(result.totalRedactions, 9);
      expect(result.output, contains('[EMAIL]'));
      expect(result.output, contains('[URL]'));
      expect(result.output, contains('[IP]'));
      expect(result.output, contains('[PHONE]'));
      expect(result.output, contains('[CARD]'));
      expect(result.output, contains('[UUID]'));
      expect(result.output, isNot(contains('ADA@example.com')));
      expect(result.output, isNot(contains('example.com/a')));
      expect(result.output, contains('999.1.1.1'));
      expect(result.output, contains('4111 1111 1111 1112'));
      expect(result.output, endsWith('.'));
      expect(result.output, contains('[UUID].'));
      expect(result.report, contains('Total redactions: 9'));
      expect(result.report, contains('Emails: 1'));
      expect(result.report, contains('Phone numbers: 3'));
    });

    test('supports generic and masked styles plus category toggles', () {
      final generic = redactText(
        'Mail ada@example.com',
        options: const TextRedactorOptions(style: TextRedactionStyle.generic),
      );
      expect(generic.output, 'Mail [REDACTED]');

      final masked = redactText(
        'ada@example.com',
        options: const TextRedactorOptions(style: TextRedactionStyle.masked),
      );
      expect(masked.output, '*' * 'ada@example.com'.length);

      final disabled = redactText(
        'ada@example.com',
        options: const TextRedactorOptions(redactEmails: false),
      );
      expect(disabled.output, 'ada@example.com');
      expect(disabled.totalRedactions, 0);

      final overlap = redactText('https://user@example.com/profile');
      expect(overlap.output, '[URL]');
      expect(overlap.countFor(TextRedactionCategory.url), 1);
      expect(overlap.countFor(TextRedactionCategory.email), 0);

      final empty = redactText('');
      expect(empty.output, '');
      expect(empty.totalRedactions, 0);
    });
  });

  group('Color Temperature Converter', () {
    test('converts Kelvin temperatures to RGB colors', () {
      final warm = colorFromKelvin(1000);
      expect(warm.r, 255);
      expect(warm.g, closeTo(68, 2));
      expect(warm.b, 0);

      final tungsten = colorFromKelvin(2700);
      expect(tungsten.r, 255);
      expect(tungsten.g, closeTo(167, 2));
      expect(tungsten.b, closeTo(87, 2));

      final daylight = colorFromKelvin(6500);
      expect(daylight.r, greaterThanOrEqualTo(250));
      expect(daylight.g, greaterThanOrEqualTo(245));
      expect(daylight.b, greaterThanOrEqualTo(240));

      final cool = colorFromKelvin(10000);
      expect(cool.b, greaterThan(cool.g));
      expect(cool.g, greaterThan(cool.r));

      final veryCool = colorFromKelvin(20000);
      expect(veryCool.b, 255);
      expect(veryCool.g, greaterThan(veryCool.r));

      expect(() => colorFromKelvin(999), throwsArgumentError);
      expect(() => colorFromKelvin(40001), throwsArgumentError);
      expect(() => colorFromKelvin(double.nan), throwsArgumentError);
      expect(() => colorFromKelvin(double.infinity), throwsArgumentError);
    });

    test('approximates Kelvin from RGB colors', () {
      for (final kelvin in [2700, 6500, 10000]) {
        final estimate = approximateKelvinFromColor(
          colorFromKelvin(kelvin.toDouble()),
        );
        const tolerance = [100, 250, 600];
        final index = kelvin == 2700 ? 0 : (kelvin == 6500 ? 1 : 2);
        expect(estimate, closeTo(kelvin, tolerance[index]));
      }
      expect(
        () => approximateKelvinFromColor(const ColorValue(256, 0, 0)),
        throwsArgumentError,
      );
      expect(
        () => approximateKelvinFromColor(const ColorValue(0, -1, 0)),
        throwsArgumentError,
      );
    });
  });

  group('INI JSON converter', () {
    test('parses sections, comments, quoted values, escapes, and types', () {
      const input = r'''
; top comment
# another comment
title = Demo App
enabled = TRUE
port = 8080
ratio = 1.5
scientific = 1e3
leading = 007
url = https://example.com/#frag
note = hello world ; inline comment
empty = # comment
quoted = "  spaced # not comment  "
single = 'it\'s ok'
multiline = "line1\nline2\tend"

[server]
host = localhost
port = 9000

[server.options]
debug = false
nested.value = raw key

[empty_section]
''';
      final parsed = parseIni(input);
      expect(parsed['title'], 'Demo App');
      expect(parsed['enabled'], true);
      expect(parsed['port'], 8080);
      expect(parsed['ratio'], 1.5);
      expect(parsed['scientific'], 1000.0);
      expect(parsed['leading'], '007');
      expect(parsed['url'], 'https://example.com/#frag');
      expect(parsed['note'], 'hello world');
      expect(parsed['empty'], '');
      expect(parsed['quoted'], '  spaced # not comment  ');
      expect(parsed['single'], "it's ok");
      expect(parsed['multiline'], 'line1\nline2\tend');
      final server = parsed['server'] as Map<String, Object?>;
      expect(server['host'], 'localhost');
      expect(server['port'], 9000);
      final options = server['options'] as Map<String, Object?>;
      expect(options['debug'], false);
      expect(options['nested.value'], 'raw key');
      expect(parsed['empty_section'], <String, Object?>{});

      final duplicate = parseIni('[a]\nx=1\nx=2\n[a.b]\ny=hello\n[a]\nz=3');
      final section = duplicate['a'] as Map<String, Object?>;
      expect(section['x'], 2);
      expect(section['z'], 3);
      expect((section['b'] as Map<String, Object?>)['y'], 'hello');

      expect(parseIni(''), isEmpty);
      final jsonText = iniToJsonText('a=1\n[server]\nport=80');
      expect(jsonDecode(jsonText), {
        'a': 1,
        'server': {'port': 80},
      });
    });

    test('serializes JSON objects to INI and round-trips', () {
      final expected = <String, dynamic>{
        'title': 'Demo App',
        'empty': '',
        'numberText': '123',
        'boolText': 'true',
        'spaced': ' padded ',
        'hash': 'a;b#c',
        'quote': 'say "hi"\\end\nnext\tline',
        'enabled': true,
        'count': 42,
        'ratio': 1.5,
        'server': {
          'host': 'localhost',
          'port': 9000,
          'options': {'debug': false, 'label': 'a, b'},
        },
        'emptySection': <String, dynamic>{},
      };
      final ini = jsonToIniText(jsonEncode(expected));
      expect(ini, contains('title = Demo App'));
      expect(ini, contains('[server]'));
      expect(ini, contains('[server.options]'));
      expect(ini, contains('[emptySection]'));
      expect(ini.indexOf('title ='), lessThan(ini.indexOf('[server]')));
      final parsed = parseIni(ini);
      expect(parsed, expected);
    });

    test('rejects malformed INI and JSON inputs', () {
      expect(() => parseIni('[unterminated'), throwsFormatException);
      expect(() => parseIni('[]'), throwsFormatException);
      expect(() => parseIni('key only'), throwsFormatException);
      expect(() => parseIni(' = 1'), throwsFormatException);
      expect(() => parseIni('a = "unterminated'), throwsFormatException);
      expect(() => parseIni('a = "ok" trailing'), throwsFormatException);
      expect(() => parseIni('a = 1\n[a]\nb = 2'), throwsFormatException);
      expect(() => parseIni('[a..b]\nx = 1'), throwsFormatException);

      expect(() => jsonToIniText('[1, 2]'), throwsFormatException);
      expect(() => jsonToIniText('"text"'), throwsFormatException);
      expect(() => jsonToIniText('null'), throwsFormatException);
      expect(() => jsonToIniText('{"a": null}'), throwsFormatException);
      expect(() => jsonToIniText('{"a": [1]}'), throwsFormatException);
      expect(() => jsonToIniText('{"a=b": 1}'), throwsFormatException);
      expect(() => jsonToIniText('{"": 1}'), throwsFormatException);
      expect(() => jsonToIniText('{" a": 1}'), throwsFormatException);
      expect(
        () => jsonToIniText('{"a": {"b.c": {"x": 1}}}'),
        throwsFormatException,
      );
      expect(() => jsonToIniText('{invalid'), throwsFormatException);
    });
  });

  group('Image Duotone', () {
    img.Image makeImage(int r, int g, int b, {int a = 255}) {
      final image = img.Image(width: 2, height: 1, numChannels: 4);
      image.setPixelRgba(0, 0, r, g, b, a);
      image.setPixelRgba(1, 0, r, g, b, a);
      return image;
    }

    test('maps weighted luminance between custom shadow and highlight', () {
      final red = ImageDuotone.apply(
        makeImage(255, 0, 0),
        shadowR: 0,
        shadowG: 0,
        shadowB: 0,
        highlightR: 255,
        highlightG: 255,
        highlightB: 255,
      );
      final redPixel = red.getPixel(0, 0);
      expect(redPixel.r, 76);
      expect(redPixel.g, 76);
      expect(redPixel.b, 76);

      final green = ImageDuotone.apply(
        makeImage(0, 255, 0),
        shadowR: 0,
        shadowG: 0,
        shadowB: 0,
        highlightR: 255,
        highlightG: 255,
        highlightB: 255,
      );
      expect(green.getPixel(0, 0).r, 150);

      final blue = ImageDuotone.apply(
        makeImage(0, 0, 255),
        shadowR: 0,
        shadowG: 0,
        shadowB: 0,
        highlightR: 255,
        highlightG: 255,
        highlightB: 255,
      );
      expect(blue.getPixel(0, 0).r, 29);

      final black = ImageDuotone.apply(
        makeImage(0, 0, 0),
        shadowR: 10,
        shadowG: 20,
        shadowB: 30,
        highlightR: 210,
        highlightG: 120,
        highlightB: 60,
      ).getPixel(0, 0);
      expect([black.r, black.g, black.b, black.a], [10, 20, 30, 255]);

      final white = ImageDuotone.apply(
        makeImage(255, 255, 255),
        shadowR: 10,
        shadowG: 20,
        shadowB: 30,
        highlightR: 210,
        highlightG: 120,
        highlightB: 60,
      ).getPixel(0, 0);
      expect([white.r, white.g, white.b], [210, 120, 60]);

      final mid = ImageDuotone.apply(
        makeImage(128, 128, 128, a: 77),
        shadowR: 10,
        shadowG: 20,
        shadowB: 30,
        highlightR: 210,
        highlightG: 120,
        highlightB: 60,
      ).getPixel(0, 0);
      expect([mid.r, mid.g, mid.b, mid.a], [110, 70, 45, 77]);
    });

    test('encodes duotone bytes as PNG or JPEG and validates inputs', () {
      final source = img.encodePng(makeImage(0, 0, 0));
      final png = ImageDuotone.applyBytes(
        Uint8List.fromList(source),
        shadowR: 10,
        shadowG: 20,
        shadowB: 30,
        highlightR: 210,
        highlightG: 120,
        highlightB: 60,
      );
      final decodedPng = img.decodeImage(png);
      expect(decodedPng, isNotNull);
      final pngPixel = decodedPng!.getPixel(0, 0);
      expect([pngPixel.r, pngPixel.g, pngPixel.b], [10, 20, 30]);

      final jpg = ImageDuotone.applyBytes(
        Uint8List.fromList(source),
        shadowR: 10,
        shadowG: 20,
        shadowB: 30,
        highlightR: 210,
        highlightG: 120,
        highlightB: 60,
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      final decodedJpg = img.decodeImage(jpg);
      expect(decodedJpg, isNotNull);
      expect(jpg.length, greaterThan(0));

      expect(
        () => ImageDuotone.apply(
          makeImage(0, 0, 0),
          shadowR: -1,
          shadowG: 0,
          shadowB: 0,
          highlightR: 255,
          highlightG: 255,
          highlightB: 255,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageDuotone.applyBytes(
          Uint8List.fromList(source),
          shadowR: 0,
          shadowG: 0,
          shadowB: 0,
          highlightR: 255,
          highlightG: 256,
          highlightB: 255,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageDuotone.applyBytes(
          Uint8List.fromList(source),
          shadowR: 0,
          shadowG: 0,
          shadowB: 0,
          highlightR: 255,
          highlightG: 255,
          highlightB: 255,
          outputFormat: 'gif',
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageDuotone.applyBytes(
          Uint8List.fromList(source),
          shadowR: 0,
          shadowG: 0,
          shadowB: 0,
          highlightR: 255,
          highlightG: 255,
          highlightB: 255,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageDuotone.applyBytes(
          Uint8List.fromList([1, 2, 3]),
          shadowR: 0,
          shadowG: 0,
          shadowB: 0,
          highlightR: 255,
          highlightG: 255,
          highlightB: 255,
        ),
        throwsFormatException,
      );
      expect(
        () => ImageDuotone.applyBytes(
          Uint8List(0),
          shadowR: 0,
          shadowG: 0,
          shadowB: 0,
          highlightR: 255,
          highlightG: 255,
          highlightB: 255,
        ),
        throwsFormatException,
      );
    });
  });

  group('Image Meme Generator', () {
    img.Image whiteImage(int width, int height) {
      final image = img.Image(width: width, height: height, numChannels: 4);
      img.fill(image, color: img.ColorRgba8(255, 255, 255, 255));
      return image;
    }

    int darkPixelCount(img.Image image, int startY, int endY) {
      var count = 0;
      for (var y = startY; y < endY; y++) {
        for (var x = 0; x < image.width; x++) {
          final pixel = image.getPixel(x, y);
          if (pixel.r < 60 && pixel.g < 60 && pixel.b < 60) count++;
        }
      }
      return count;
    }

    test('draws outlined captions and preserves source image', () {
      final source = whiteImage(320, 240);
      final result = ImageMeme.apply(
        source,
        topText: 'top text',
        bottomText: 'bottom text',
        size: MemeTextSize.large,
      );
      expect(result.width, 320);
      expect(result.height, 240);
      final sourcePixel = source.getPixel(0, 0);
      expect([sourcePixel.r, sourcePixel.g, sourcePixel.b], [255, 255, 255]);
      expect(darkPixelCount(result, 0, 120), greaterThan(0));
      expect(darkPixelCount(result, 120, 240), greaterThan(0));

      final topOnly = ImageMeme.apply(whiteImage(320, 240), topText: 'hello');
      expect(darkPixelCount(topOnly, 0, 120), greaterThan(0));
      expect(darkPixelCount(topOnly, 160, 240), 0);

      final bottomOnly = ImageMeme.apply(
        whiteImage(320, 240),
        topText: '',
        bottomText: 'world',
      );
      expect(darkPixelCount(bottomOnly, 0, 80), 0);
      expect(darkPixelCount(bottomOnly, 120, 240), greaterThan(0));

      final styled = ImageMeme.apply(
        whiteImage(200, 160),
        topText: 'yellow',
        size: MemeTextSize.small,
        textR: 255,
        textG: 221,
        textB: 0,
        uppercase: false,
      );
      var yellowPixels = 0;
      for (var y = 0; y < styled.height; y++) {
        for (var x = 0; x < styled.width; x++) {
          final pixel = styled.getPixel(x, y);
          if (pixel.r == 255 && pixel.g == 221 && pixel.b == 0) {
            yellowPixels++;
          }
        }
      }
      expect(yellowPixels, greaterThan(0));
    });

    test('encodes meme bytes and validates parameters', () {
      final source = Uint8List.fromList(img.encodePng(whiteImage(160, 120)));
      final png = ImageMeme.applyBytes(
        source,
        topText: 'TOP',
        bottomText: 'BOTTOM',
        size: MemeTextSize.medium,
      );
      final decodedPng = img.decodeImage(png);
      expect(decodedPng, isNotNull);
      expect(decodedPng!.width, 160);
      expect(decodedPng.height, 120);

      final jpg = ImageMeme.applyBytes(
        source,
        topText: 'TOP',
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      expect(img.decodeImage(jpg), isNotNull);
      expect(jpg.length, greaterThan(0));

      expect(
        () =>
            ImageMeme.apply(whiteImage(10, 10), topText: '  ', bottomText: ''),
        throwsArgumentError,
      );
      expect(
        () => ImageMeme.apply(whiteImage(10, 10), topText: 'x', textR: 256),
        throwsArgumentError,
      );
      expect(
        () => ImageMeme.apply(whiteImage(10, 10), topText: 'x', outlineG: -1),
        throwsArgumentError,
      );
      expect(
        () => ImageMeme.apply(whiteImage(10, 10), topText: 'x', margin: -1),
        throwsArgumentError,
      );
      expect(
        () => ImageMeme.applyBytes(source, topText: 'x', outputFormat: 'gif'),
        throwsArgumentError,
      );
      expect(
        () => ImageMeme.applyBytes(
          source,
          topText: 'x',
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageMeme.applyBytes(Uint8List.fromList([1, 2, 3]), topText: 'x'),
        throwsFormatException,
      );
    });
  });

  group('PBKDF2 Key Derivation', () {
    String toHex(List<int> bytes) =>
        bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

    test('matches PBKDF2-HMAC reference vectors', () {
      expect(
        toHex(
          derivePbkdf2Key(
            password: 'password',
            salt: 'salt',
            iterations: 1,
            keyLengthBytes: 20,
            algorithm: Pbkdf2Algorithm.sha1,
          ),
        ),
        '0c60c80f961f0e71f3a9b524af6012062fe037a6',
      );
      expect(
        toHex(
          derivePbkdf2Key(
            password: 'password',
            salt: 'salt',
            iterations: 2,
            keyLengthBytes: 20,
            algorithm: Pbkdf2Algorithm.sha1,
          ),
        ),
        'ea6c014dc72d6f8ccd1ed92ace1d41f0d8de8957',
      );
      expect(
        toHex(
          derivePbkdf2Key(
            password: 'password',
            salt: 'salt',
            iterations: 4096,
            keyLengthBytes: 20,
            algorithm: Pbkdf2Algorithm.sha1,
          ),
        ),
        '4b007901b765489abead49d926f721d065a429c1',
      );
      expect(
        toHex(
          derivePbkdf2Key(
            password: 'password',
            salt: 'salt',
            iterations: 1,
            keyLengthBytes: 32,
            algorithm: Pbkdf2Algorithm.sha256,
          ),
        ),
        '120fb6cffcf8b32c43e7225256c4f837'
        'a86548c92ccc35480805987cb70be17b',
      );
      expect(
        toHex(
          derivePbkdf2Key(
            password: 'password',
            salt: 'salt',
            iterations: 2,
            keyLengthBytes: 32,
            algorithm: Pbkdf2Algorithm.sha256,
          ),
        ),
        'ae4d0c95af6b46d32d0adff928f06dd0'
        '2a303f8ef3c251dfd6e2d85a95474c43',
      );
      expect(
        toHex(
          derivePbkdf2Key(
            password: 'password',
            salt: 'salt',
            iterations: 1,
            keyLengthBytes: 64,
            algorithm: Pbkdf2Algorithm.sha512,
          ),
        ),
        '867f70cf1ade02cff3752599a3a53dc4'
        'af34c7a669815ae5d513554e1c8cf252'
        'c02d470a285a0501bad999bfe943c08f'
        '050235d7d68b1da55e63f73b60a57fce',
      );

      final bytesKey = derivePbkdf2KeyBytes(
        password: utf8.encode('password'),
        salt: utf8.encode('salt'),
        iterations: 2,
        keyLengthBytes: 48,
        algorithm: Pbkdf2Algorithm.sha256,
      );
      expect(bytesKey.length, 48);
      expect(
        toHex(bytesKey.sublist(0, 32)),
        'ae4d0c95af6b46d32d0adff928f06dd0'
        '2a303f8ef3c251dfd6e2d85a95474c43',
      );
      expect(Pbkdf2Algorithm.values.map((value) => value.label).toList(), [
        'SHA-1',
        'SHA-256',
        'SHA-512',
      ]);
    });

    test('rejects invalid PBKDF2 parameters', () {
      expect(
        () => derivePbkdf2Key(password: '', salt: 'salt', iterations: 1),
        throwsArgumentError,
      );
      expect(
        () => derivePbkdf2Key(password: 'pw', salt: '', iterations: 1),
        throwsArgumentError,
      );
      expect(
        () => derivePbkdf2Key(password: 'pw', salt: 'salt', iterations: 0),
        throwsArgumentError,
      );
      expect(
        () =>
            derivePbkdf2Key(password: 'pw', salt: 'salt', iterations: 10000001),
        throwsArgumentError,
      );
      expect(
        () => derivePbkdf2Key(password: 'pw', salt: 'salt', keyLengthBytes: 0),
        throwsArgumentError,
      );
      expect(
        () =>
            derivePbkdf2Key(password: 'pw', salt: 'salt', keyLengthBytes: 1025),
        throwsArgumentError,
      );
    });
  });

  group('Fake Data Generator', () {
    test('generates deterministic records in JSON and CSV', () {
      const fields = [
        FakeDataField.fullName,
        FakeDataField.email,
        FakeDataField.phone,
        FakeDataField.address,
        FakeDataField.company,
        FakeDataField.jobTitle,
        FakeDataField.username,
        FakeDataField.website,
        FakeDataField.uuid,
      ];
      final records = FakeDataGenerator.generate(
        count: 5,
        seed: 7,
        fields: fields,
      );
      expect(records.length, 5);
      expect(records.first.keys.toList(), [
        for (final field in fields) field.label,
      ]);
      expect(
        FakeDataGenerator.generate(count: 5, seed: 7, fields: fields),
        records,
      );
      final emails = <String>{};
      for (final record in records) {
        expect(record['Full name'], contains(' '));
        expect(record['Email'], matches(r'^[a-z0-9.]+@[a-z.]+$'));
        expect(emails.add(record['Email']!), isTrue);
        expect(record['Phone'], startsWith('+1 (555) '));
        expect(record['Address'], contains(', '));
        expect(record['Company'], isNotEmpty);
        expect(record['Job title'], isNotEmpty);
        expect(record['Username'], contains('_'));
        expect(record['Website'], startsWith('https://'));
        expect(
          record['UUID'],
          matches(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-'
            r'[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        );
      }
      final otherSeed = FakeDataGenerator.generate(
        count: 5,
        seed: 8,
        fields: fields,
      );
      expect(otherSeed.first['Email'], isNot(records.first['Email']));

      final subset = FakeDataGenerator.generate(
        count: 2,
        seed: 1,
        fields: [FakeDataField.email, FakeDataField.country],
      );
      expect(subset.first.keys.toList(), ['Email', 'Country']);

      final jsonDecoded = jsonDecode(FakeDataGenerator.formatJson(records));
      expect(jsonDecoded, isA<List<dynamic>>());
      expect((jsonDecoded as List<dynamic>).length, 5);
      expect(
        (jsonDecoded.first as Map<String, dynamic>)['Email'],
        records.first['Email'],
      );

      final csv = FakeDataGenerator.formatCsv(records);
      final lines = csv.split('\n');
      expect(lines.length, 6);
      expect(lines.first, fields.map((field) => field.label).join(','));
      expect(
        FakeDataGenerator.formatCsv([
          {'Name': 'Doe, Jane', 'Note': 'say "hi"'},
        ]),
        'Name,Note\n"Doe, Jane","say ""hi"""',
      );
      expect(FakeDataGenerator.formatCsv(const []), '');
    });

    test('validates fake data options', () {
      expect(() => FakeDataGenerator.generate(count: 0), throwsArgumentError);
      expect(
        () => FakeDataGenerator.generate(count: 1001),
        throwsArgumentError,
      );
      expect(
        () => FakeDataGenerator.generate(fields: const []),
        throwsArgumentError,
      );
    });
  });

  group('Work Hours Calculator', () {
    test('calculates worked time, overtime, and estimated pay', () {
      final standard = calculateWorkHours(
        start: DateTime(2026, 1, 1, 9),
        end: DateTime(2026, 1, 1, 17),
        breakMinutes: 30,
        hourlyRate: 20,
      );
      expect(standard.elapsedMinutes, 480);
      expect(standard.breakMinutes, 30);
      expect(standard.workedMinutes, 450);
      expect(standard.workedHours, closeTo(7.5, 1e-12));
      expect(standard.regularHours, closeTo(7.5, 1e-12));
      expect(standard.overtimeHours, 0);
      expect(standard.regularPay, closeTo(150, 1e-12));
      expect(standard.overtimePay, 0);
      expect(standard.totalPay, closeTo(150, 1e-12));

      final longShift = calculateWorkHours(
        start: DateTime(2026, 1, 1, 9),
        end: DateTime(2026, 1, 1, 19),
        breakMinutes: 60,
        hourlyRate: 20,
        overtimeAfterHours: 8,
        overtimeMultiplier: 1.5,
      );
      expect(longShift.elapsedMinutes, 600);
      expect(longShift.workedMinutes, 540);
      expect(longShift.regularMinutes, 480);
      expect(longShift.overtimeMinutes, 60);
      expect(longShift.regularHours, closeTo(8, 1e-12));
      expect(longShift.overtimeHours, closeTo(1, 1e-12));
      expect(longShift.regularPay, closeTo(160, 1e-12));
      expect(longShift.overtimePay, closeTo(30, 1e-12));
      expect(longShift.totalPay, closeTo(190, 1e-12));

      final custom = calculateWorkHours(
        start: DateTime(2026, 1, 1, 9),
        end: DateTime(2026, 1, 1, 15),
        hourlyRate: 10,
        overtimeAfterHours: 4,
        overtimeMultiplier: 2,
      );
      expect(custom.regularMinutes, 240);
      expect(custom.overtimeMinutes, 120);
      expect(custom.totalPay, closeTo(80, 1e-12));

      final overnight = calculateWorkHours(
        start: DateTime(2026, 1, 1, 22),
        end: DateTime(2026, 1, 2, 6),
        breakMinutes: 30,
      );
      expect(overnight.elapsedMinutes, 480);
      expect(overnight.workedMinutes, 450);

      expect(formatWorkDuration(0), '0m');
      expect(formatWorkDuration(-10), '0m');
      expect(formatWorkDuration(59), '59m');
      expect(formatWorkDuration(60), '1h');
      expect(formatWorkDuration(90), '1h 30m');
      expect(formatWorkDuration(1500), '25h');
    });

    test('rejects invalid work hours parameters', () {
      final start = DateTime(2026, 1, 1, 9);
      expect(
        () => calculateWorkHours(start: start, end: start),
        throwsArgumentError,
      );
      expect(
        () => calculateWorkHours(
          start: start,
          end: start.subtract(const Duration(minutes: 30)),
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateWorkHours(
          start: start,
          end: start.add(const Duration(seconds: 30)),
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateWorkHours(
          start: start,
          end: start.add(const Duration(hours: 8)),
          breakMinutes: -1,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateWorkHours(
          start: start,
          end: start.add(const Duration(hours: 8)),
          breakMinutes: 480,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateWorkHours(
          start: start,
          end: start.add(const Duration(hours: 8)),
          hourlyRate: -1,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateWorkHours(
          start: start,
          end: start.add(const Duration(hours: 8)),
          hourlyRate: double.nan,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateWorkHours(
          start: start,
          end: start.add(const Duration(hours: 8)),
          overtimeAfterHours: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateWorkHours(
          start: start,
          end: start.add(const Duration(hours: 8)),
          overtimeAfterHours: 25,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateWorkHours(
          start: start,
          end: start.add(const Duration(hours: 8)),
          overtimeMultiplier: 0.5,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateWorkHours(
          start: start,
          end: start.add(const Duration(hours: 8)),
          overtimeMultiplier: 6,
        ),
        throwsArgumentError,
      );
    });
  });

  group('JSON5 to JSON converter', () {
    test('parses JSON5 comments, keys, strings, numbers, and commas', () {
      const input = r'''
{
  // single-line comment
  unquoted: 'single quoted',
  "double": "line\nbreak",
  trailing: [1, 2, 3,],
  hex: 0xFF,
  negativeHex: -0x10,
  plus: +5,
  decimal: .5,
  trailingDot: 5.,
  exponent: 1e3,
  nested: { a: true, b: false, c: null, },
  escaped: 'it\'s \x41 \u0042',
  $valid_1: 7,
  /* block comment */
}
''';
      final parsed = parseJson5(input) as Map<String, dynamic>;
      expect(parsed['unquoted'], 'single quoted');
      expect(parsed['double'], 'line\nbreak');
      expect(parsed['trailing'], [1, 2, 3]);
      expect(parsed['hex'], 255);
      expect(parsed['negativeHex'], -16);
      expect(parsed['plus'], 5);
      expect(parsed['decimal'], 0.5);
      expect(parsed['trailingDot'], 5.0);
      expect(parsed['exponent'], 1000.0);
      expect(parsed['escaped'], "it's A B");
      expect(parsed[r'$valid_1'], 7);
      expect(parsed['nested'], {'a': true, 'b': false, 'c': null});
      expect(jsonDecode(json5ToJsonText(input)), parsed);

      final escaped =
          parseJson5(r"{ a: 'tab\tend', b: '\u0041\x42', c: 'quote\'slash\\' }")
              as Map<String, dynamic>;
      expect(escaped['a'], 'tab\tend');
      expect(escaped['b'], 'AB');
      expect(escaped['c'], "quote'slash\\");

      final continued = parseJson5("'hello \\\nworld'") as String;
      expect(continued, 'hello world');
      expect(parseJson5('[true, // ok\n false,]'), [true, false]);
      expect(parseJson5('42'), 42);
      expect(parseJson5('"hi"'), 'hi');
      expect(parseJson5('null'), isNull);
      expect((parseJson5('{a:1,a:2}') as Map<String, dynamic>)['a'], 2);
      expect(parseJson5('\uFEFF{ a: 1 }'), {'a': 1});
    });

    test('rejects malformed JSON5 input', () {
      const invalidInputs = [
        '',
        '   ',
        '{',
        '[1, 2',
        '{a:1',
        '{a 1}',
        '{a:1,,}',
        '{"a":1 "b":2}',
        '[1 2]',
        '"unterminated',
        "'unterminated",
        r'"bad\x1G"',
        r'"bad\u12"',
        '/* unterminated',
        '// only comment',
        '+Infinity',
        '-NaN',
        '1e999',
        '0x',
        '0xG',
        '.',
        '{a:1} trailing',
        'truex',
        '{a: }',
      ];
      for (final input in invalidInputs) {
        expect(
          () => parseJson5(input),
          throwsFormatException,
          reason: 'Expected JSON5 error for: $input',
        );
      }
    });
  });

  group('CSV Filter & Sort', () {
    const csv =
        'name,city,score\n'
        'Alice,Paris,92\n'
        'Bob,London,78\n'
        'Charlie,Paris,85\n'
        'Dana,London,88\n';

    test('filters, sorts, and projects CSV rows', () {
      final filtered = filterAndSortCsv(
        csv,
        filterColumn: 1,
        filterOperator: CsvFilterOperator.equals,
        filterValue: 'paris',
      );
      expect(filtered.header, ['name', 'city', 'score']);
      expect(filtered.inputRowCount, 4);
      expect(filtered.outputRowCount, 2);
      expect(filtered.removedRowCount, 2);
      expect(filtered.rows, [
        ['Alice', 'Paris', '92'],
        ['Charlie', 'Paris', '85'],
      ]);
      expect(filtered.csv, 'name,city,score\nAlice,Paris,92\nCharlie,Paris,85');

      final sorted = filterAndSortCsv(csv, sortColumn: 2, sortDescending: true);
      expect(sorted.rows.map((row) => row[0]).toList(), [
        'Alice',
        'Dana',
        'Charlie',
        'Bob',
      ]);

      final high = filterAndSortCsv(
        csv,
        filterColumn: 2,
        filterOperator: CsvFilterOperator.greaterOrEqual,
        filterValue: '85',
        sortColumn: 0,
      );
      expect(high.rows.map((row) => row[0]).toList(), [
        'Alice',
        'Charlie',
        'Dana',
      ]);

      final insensitive = filterAndSortCsv(
        csv,
        filterColumn: 1,
        filterOperator: CsvFilterOperator.contains,
        filterValue: 'PAR',
      );
      expect(insensitive.outputRowCount, 2);
      final sensitive = filterAndSortCsv(
        csv,
        filterColumn: 1,
        filterOperator: CsvFilterOperator.contains,
        filterValue: 'PAR',
        caseSensitive: true,
      );
      expect(sensitive.outputRowCount, 0);

      final projected = filterAndSortCsv(
        csv,
        sortColumn: 2,
        sortDescending: true,
        selectedColumns: [0, 2],
      );
      expect(projected.header, ['name', 'score']);
      expect(
        projected.csv,
        'name,score\nAlice,92\nDana,88\nCharlie,85\nBob,78',
      );

      const emptyCells = 'id,note\n1,hello\n2,\n3,   \n';
      final empty = filterAndSortCsv(
        emptyCells,
        filterColumn: 1,
        filterOperator: CsvFilterOperator.isEmpty,
      );
      expect(empty.rows.map((row) => row[0]).toList(), ['2', '3']);
      final nonEmpty = filterAndSortCsv(
        emptyCells,
        filterColumn: 1,
        filterOperator: CsvFilterOperator.isNotEmpty,
      );
      expect(nonEmpty.rows.map((row) => row[0]).toList(), ['1']);
      final notEquals = filterAndSortCsv(
        emptyCells,
        filterColumn: 1,
        filterOperator: CsvFilterOperator.notEquals,
        filterValue: 'hello',
      );
      expect(notEquals.outputRowCount, 2);
      final starts = filterAndSortCsv(
        emptyCells,
        filterColumn: 1,
        filterOperator: CsvFilterOperator.startsWith,
        filterValue: 'he',
      );
      expect(starts.rows.single[0], '1');
      final ends = filterAndSortCsv(
        emptyCells,
        filterColumn: 1,
        filterOperator: CsvFilterOperator.endsWith,
        filterValue: 'lo',
      );
      expect(ends.rows.single[0], '1');
      final less = filterAndSortCsv(
        csv,
        filterColumn: 2,
        filterOperator: CsvFilterOperator.lessThan,
        filterValue: '86',
      );
      expect(less.rows.map((row) => row[0]).toList(), ['Bob', 'Charlie']);
      final greater = filterAndSortCsv(
        csv,
        filterColumn: 2,
        filterOperator: CsvFilterOperator.greaterThan,
        filterValue: '88',
      );
      expect(greater.rows.map((row) => row[0]).toList(), ['Alice']);
      final lessEqual = filterAndSortCsv(
        csv,
        filterColumn: 2,
        filterOperator: CsvFilterOperator.lessOrEqual,
        filterValue: '85',
      );
      expect(lessEqual.rows.map((row) => row[0]).toList(), ['Bob', 'Charlie']);
      final nonNumeric = filterAndSortCsv(
        csv,
        filterColumn: 0,
        filterOperator: CsvFilterOperator.greaterThan,
        filterValue: '10',
      );
      expect(nonNumeric.outputRowCount, 0);

      final headerless = filterAndSortCsv(
        'a,2\nb,1\nc,3',
        hasHeader: false,
        sortColumn: 1,
      );
      expect(headerless.header, isNull);
      expect(headerless.rows, [
        ['b', '1'],
        ['a', '2'],
        ['c', '3'],
      ]);
      expect(headerless.csv, 'b,1\na,2\nc,3');

      final semicolon = filterAndSortCsv(
        'name;score\na;10\nb;20',
        delimiter: ';',
        sortColumn: 1,
        sortDescending: true,
      );
      expect(semicolon.csv, 'name;score\nb;20\na;10');

      final headerOnly = filterAndSortCsv('name,score\n');
      expect(headerOnly.inputRowCount, 0);
      expect(headerOnly.csv, 'name,score');
    });

    test('rejects invalid CSV filter options', () {
      expect(() => filterAndSortCsv(''), throwsFormatException);
      expect(() => filterAndSortCsv(csv, delimiter: 'ab'), throwsArgumentError);
      expect(() => filterAndSortCsv(csv, filterColumn: 9), throwsArgumentError);
      expect(() => filterAndSortCsv(csv, sortColumn: -1), throwsArgumentError);
      expect(
        () => filterAndSortCsv(csv, selectedColumns: const []),
        throwsArgumentError,
      );
      expect(
        () => filterAndSortCsv(csv, selectedColumns: [5]),
        throwsArgumentError,
      );
      expect(
        () => filterAndSortCsv('a,b\n"unterminated'),
        throwsFormatException,
      );
    });
  });

  group('Color Difference Calculator', () {
    test('converts sRGB to Lab and computes Delta E metrics', () {
      final white = colorToLab(const ColorValue(255, 255, 255));
      expect(white.l, closeTo(100, 0.01));
      expect(white.a, closeTo(0, 0.01));
      expect(white.b, closeTo(0, 0.01));

      final black = colorToLab(const ColorValue(0, 0, 0));
      expect(black.l, closeTo(0, 1e-9));
      expect(black.a, closeTo(0, 1e-9));
      expect(black.b, closeTo(0, 1e-9));

      final red = colorToLab(const ColorValue(255, 0, 0));
      expect(red.l, closeTo(53.24, 0.1));
      expect(red.a, closeTo(80.09, 0.1));
      expect(red.b, closeTo(67.20, 0.1));

      final gray = colorToLab(const ColorValue(128, 128, 128));
      expect(gray.l, closeTo(53.585, 0.05));
      expect(gray.a.abs(), lessThan(0.01));
      expect(gray.b.abs(), lessThan(0.01));

      expect(deltaE76(black, white), closeTo(100, 0.01));
      expect(deltaE76(red, red), 0);
      expect(deltaE2000(red, red), closeTo(0, 1e-9));

      const sharmaPairs = [
        (ColorLab(50, 2.6772, -79.7751), ColorLab(50, 0, -82.7485), 2.0425),
        (ColorLab(50, 3.1571, -77.2803), ColorLab(50, 0, -82.7485), 2.8615),
        (ColorLab(50, 2.8361, -74.02), ColorLab(50, 0, -82.7485), 3.4412),
        (ColorLab(50, -1.3802, -84.2814), ColorLab(50, 0, -82.7485), 1.0),
        (ColorLab(50, -1.1848, -84.8006), ColorLab(50, 0, -82.7485), 1.0),
        (ColorLab(50, -0.9009, -85.5211), ColorLab(50, 0, -82.7485), 1.0),
      ];
      for (final (first, second, expected) in sharmaPairs) {
        expect(deltaE2000(first, second), closeTo(expected, 1e-4));
        expect(deltaE2000(second, first), closeTo(expected, 1e-4));
      }

      final blue = colorToLab(const ColorValue(0, 0, 255));
      expect(deltaE2000(red, blue), closeTo(deltaE2000(blue, red), 1e-9));
      expect(describeDeltaE(0.5), 'Imperceptible difference');
      expect(describeDeltaE(1.5), 'Very close colors');
      expect(describeDeltaE(5), 'Noticeable difference');
      expect(describeDeltaE(25), 'Clearly different colors');
    });
  });

  group('Image Vignette', () {
    img.Image solidImage(int width, int height, int value, {int alpha = 255}) {
      final image = img.Image(width: width, height: height, numChannels: 4);
      img.fill(image, color: img.ColorRgba8(value, value, value, alpha));
      return image;
    }

    test('blends edges toward the vignette color and preserves alpha', () {
      final source = solidImage(5, 5, 255, alpha: 128);
      final result = ImageVignette.apply(source, strength: 0.8, radius: 0);
      final center = result.getPixel(2, 2);
      expect([center.r, center.g, center.b, center.a], [255, 255, 255, 128]);
      final corner = result.getPixel(0, 0);
      expect([corner.r, corner.g, corner.b, corner.a], [51, 51, 51, 128]);
      final sourcePixel = source.getPixel(0, 0);
      expect([sourcePixel.r, sourcePixel.g, sourcePixel.b], [255, 255, 255]);

      final inverted = ImageVignette.apply(
        solidImage(5, 5, 0),
        strength: 1,
        radius: 0,
        colorR: 255,
        colorG: 255,
        colorB: 255,
      );
      expect(inverted.getPixel(2, 2).r, 0);
      expect(inverted.getPixel(0, 0).r, 255);

      final wideRadius = ImageVignette.apply(
        solidImage(7, 7, 255),
        strength: 1,
        radius: 1,
      );
      expect(wideRadius.getPixel(0, 3).r, 255);
      expect(wideRadius.getPixel(0, 0).r, lessThan(255));

      final unchanged = ImageVignette.apply(source, strength: 0, radius: 0.4);
      final unchangedPixel = unchanged.getPixel(0, 0);
      expect(
        [unchangedPixel.r, unchangedPixel.g, unchangedPixel.b],
        [255, 255, 255],
      );
    });

    test('encodes vignette bytes and validates options', () {
      final source = Uint8List.fromList(img.encodePng(solidImage(6, 6, 200)));
      final png = ImageVignette.applyBytes(source, strength: 0.5, radius: 0.2);
      final decodedPng = img.decodeImage(png);
      expect(decodedPng, isNotNull);
      expect(decodedPng!.width, 6);
      expect(decodedPng.height, 6);

      final jpg = ImageVignette.applyBytes(
        source,
        outputFormat: 'jpg',
        jpegQuality: 85,
      );
      expect(img.decodeImage(jpg), isNotNull);

      expect(
        () => ImageVignette.apply(solidImage(4, 4, 255), strength: -0.1),
        throwsArgumentError,
      );
      expect(
        () => ImageVignette.apply(solidImage(4, 4, 255), strength: 1.1),
        throwsArgumentError,
      );
      expect(
        () => ImageVignette.apply(solidImage(4, 4, 255), radius: -0.1),
        throwsArgumentError,
      );
      expect(
        () => ImageVignette.apply(solidImage(4, 4, 255), radius: 1.1),
        throwsArgumentError,
      );
      expect(
        () => ImageVignette.apply(solidImage(4, 4, 255), colorR: 256),
        throwsArgumentError,
      );
      expect(
        () => ImageVignette.applyBytes(source, outputFormat: 'gif'),
        throwsArgumentError,
      );
      expect(
        () => ImageVignette.applyBytes(
          source,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageVignette.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('CRC32 Calculator', () {
    test('computes standard CRC-32 checksums', () {
      expect(crc32(const []), 0);
      expect(crc32Hex(0), '00000000');
      expect(crc32Hex(0xA), '0000000A');
      expect(crc32(utf8.encode('123456789')), 0xCBF43926);
      expect(crc32Hex(crc32(utf8.encode('123456789'))), 'CBF43926');
      expect(crc32(utf8.encode('hello')), 0x3610A686);
      expect(crc32(const [0, 1, 2, 255]), 0x3FB23824);
      expect(crc32(List<int>.generate(256, (index) => index)), 0x29058C73);
    });
  });

  group('CSV Group & Aggregate', () {
    const csv =
        'region,amount,note\n'
        'East,10,a\n'
        'West,5,b\n'
        'East,20,c\n'
        'West,15,d\n'
        'North,0.1,e\n'
        'North,0.2,f\n';

    test('groups rows and computes aggregates', () {
      final sum = groupAndAggregateCsv(
        csv,
        groupColumn: 0,
        aggregate: CsvAggregate.sum,
        valueColumn: 1,
      );
      expect(sum.headers, ['region', 'Sum of amount']);
      expect(sum.inputRowCount, 6);
      expect(sum.groupCount, 3);
      expect(sum.rows, [
        ['East', '30'],
        ['West', '20'],
        ['North', '0.3'],
      ]);
      expect(sum.csv, 'region,Sum of amount\nEast,30\nWest,20\nNorth,0.3');

      final average = groupAndAggregateCsv(
        csv,
        groupColumn: 0,
        aggregate: CsvAggregate.average,
        valueColumn: 1,
      );
      expect(average.rows, [
        ['East', '15'],
        ['West', '10'],
        ['North', '0.15'],
      ]);

      final minimum = groupAndAggregateCsv(
        csv,
        groupColumn: 0,
        aggregate: CsvAggregate.min,
        valueColumn: 1,
      );
      expect(minimum.rows, [
        ['East', '10'],
        ['West', '5'],
        ['North', '0.1'],
      ]);

      final maximum = groupAndAggregateCsv(
        csv,
        groupColumn: 0,
        aggregate: CsvAggregate.max,
        valueColumn: 1,
      );
      expect(maximum.rows, [
        ['East', '20'],
        ['West', '15'],
        ['North', '0.2'],
      ]);

      final count = groupAndAggregateCsv(
        csv,
        groupColumn: 0,
        aggregate: CsvAggregate.count,
      );
      expect(count.headers, ['region', 'Count']);
      expect(count.rows, [
        ['East', '2'],
        ['West', '2'],
        ['North', '2'],
      ]);
    });

    test('handles non-numeric values, delimiters, and headerless CSV', () {
      const mixed =
          'group,value\n'
          'A,10\n'
          'A,n/a\n'
          'A,20\n'
          'B,5\n';
      final sum = groupAndAggregateCsv(
        mixed,
        groupColumn: 0,
        aggregate: CsvAggregate.sum,
        valueColumn: 1,
      );
      expect(sum.rows, [
        ['A', '30'],
        ['B', '5'],
      ]);
      final count = groupAndAggregateCsv(
        mixed,
        groupColumn: 0,
        aggregate: CsvAggregate.count,
      );
      expect(count.rows, [
        ['A', '3'],
        ['B', '1'],
      ]);
      final average = groupAndAggregateCsv(
        mixed,
        groupColumn: 0,
        aggregate: CsvAggregate.average,
        valueColumn: 1,
      );
      expect(average.rows, [
        ['A', '15'],
        ['B', '5'],
      ]);
      final onlyNonNumeric = groupAndAggregateCsv(
        'g,v\nA,x\nB,1',
        groupColumn: 0,
        aggregate: CsvAggregate.average,
        valueColumn: 1,
      );
      expect(onlyNonNumeric.rows, [
        ['A', ''],
        ['B', '1'],
      ]);
      final noNumbersSum = groupAndAggregateCsv(
        'g,v\nA,x\nB,1',
        groupColumn: 0,
        aggregate: CsvAggregate.sum,
        valueColumn: 1,
      );
      expect(noNumbersSum.rows, [
        ['A', '0'],
        ['B', '1'],
      ]);
      final noNumbersMin = groupAndAggregateCsv(
        'g,v\nA,x',
        groupColumn: 0,
        aggregate: CsvAggregate.min,
        valueColumn: 1,
      );
      expect(noNumbersMin.rows, [
        ['A', ''],
      ]);

      final semicolon = groupAndAggregateCsv(
        'region;amount\nEast;10\nWest;5\nEast;5',
        delimiter: ';',
        groupColumn: 0,
        aggregate: CsvAggregate.sum,
        valueColumn: 1,
      );
      expect(semicolon.csv, 'region;Sum of amount\nEast;15\nWest;5');

      final headerless = groupAndAggregateCsv(
        'A,10\nB,5\nA,20',
        hasHeader: false,
        groupColumn: 0,
        aggregate: CsvAggregate.sum,
        valueColumn: 1,
      );
      expect(headerless.headers, ['Group', 'Sum of Column 2']);
      expect(headerless.csv, 'Group,Sum of Column 2\nA,30\nB,5');
    });

    test('rejects invalid grouping options', () {
      expect(
        () => groupAndAggregateCsv('', groupColumn: 0),
        throwsFormatException,
      );
      expect(
        () => groupAndAggregateCsv(csv, delimiter: 'ab', groupColumn: 0),
        throwsArgumentError,
      );
      expect(
        () => groupAndAggregateCsv(csv, groupColumn: -1),
        throwsArgumentError,
      );
      expect(
        () => groupAndAggregateCsv(csv, groupColumn: 9),
        throwsArgumentError,
      );
      expect(
        () => groupAndAggregateCsv(csv, groupColumn: 0),
        throwsArgumentError,
      );
      expect(
        () => groupAndAggregateCsv(
          csv,
          groupColumn: 0,
          aggregate: CsvAggregate.sum,
          valueColumn: 9,
        ),
        throwsArgumentError,
      );
      expect(
        () => groupAndAggregateCsv(
          csv,
          groupColumn: 0,
          aggregate: CsvAggregate.count,
          valueColumn: 9,
        ),
        throwsArgumentError,
      );
      expect(
        () => groupAndAggregateCsv('a,b\n"unterminated', groupColumn: 0),
        throwsFormatException,
      );
    });
  });

  group('Playfair Cipher', () {
    test('builds key squares and matches reference vectors', () {
      final square = buildPlayfairSquare('PLAYFAIR EXAMPLE');
      expect(square.length, 25);
      expect(square.join(), 'PLAYFIREXMBCDGHKNOQSTUVWZ');
      expect(square.contains('J'), isFalse);
      expect(square.toSet().length, 25);

      const cipher = 'BMODZBXDNABEKUDMUIXMMOUVIF';
      expect(
        playfairEncrypt(
          'Hide the gold in the tree stump',
          key: 'PLAYFAIR EXAMPLE',
        ),
        cipher,
      );
      expect(
        playfairDecrypt(cipher, key: 'PLAYFAIR EXAMPLE'),
        'HIDETHEGOLDINTHETREESTUMP',
      );
      expect(playfairEncrypt('instruments', key: 'MONARCHY'), 'GATLMZCLRQXA');
      expect(playfairDecrypt('GATLMZCLRQXA', key: 'MONARCHY'), 'INSTRUMENTS');
      expect(playfairEncrypt('HELLO WORLD', key: 'KEYWORD'), 'GYIZSCOKCFBU');
      expect(playfairDecrypt('GYIZSCOKCFBU', key: 'KEYWORD'), 'HELLOWORLD');
    });

    test('handles fillers, J merging, and validation', () {
      expect(
        playfairDecrypt(
          playfairEncrypt('BOOK', key: 'KEYWORD'),
          key: 'KEYWORD',
        ),
        'BOOK',
      );
      expect(
        playfairDecrypt(playfairEncrypt('A', key: 'KEYWORD'), key: 'KEYWORD'),
        'A',
      );
      expect(
        playfairDecrypt(
          playfairEncrypt('BALLOON', key: 'MONARCHY'),
          key: 'MONARCHY',
        ),
        'BALOON'.replaceFirst('LO', 'LLO'),
      );
      expect(playfairEncrypt('123 !!!', key: 'KEYWORD'), '');
      expect(playfairDecrypt('', key: 'KEYWORD'), '');
      expect(
        () => playfairDecrypt('ABC', key: 'KEYWORD'),
        throwsFormatException,
      );
      expect(buildPlayfairSquare('').join(), 'ABCDEFGHIKLMNOPQRSTUVWXYZ');
      expect(buildPlayfairSquare('JJJ').first, 'I');
    });
  });

  group('Image Posterize', () {
    img.Image sampleImage() {
      final image = img.Image(width: 2, height: 1, numChannels: 4);
      image.setPixelRgba(0, 0, 100, 200, 50, 77);
      image.setPixelRgba(1, 0, 0, 255, 255, 255);
      return image;
    }

    test('quantizes channels to the requested number of levels', () {
      final two = ImagePosterize.apply(sampleImage(), levels: 2);
      final first = two.getPixel(0, 0);
      expect([first.r, first.g, first.b, first.a], [0, 255, 0, 77]);
      final second = two.getPixel(1, 0);
      expect([second.r, second.g, second.b, second.a], [0, 255, 255, 255]);

      final four = ImagePosterize.apply(sampleImage(), levels: 4);
      final quantized = four.getPixel(0, 0);
      expect(
        [quantized.r, quantized.g, quantized.b, quantized.a],
        [85, 170, 85, 77],
      );

      final gray = img.Image(width: 1, height: 1, numChannels: 4);
      gray.setPixelRgba(0, 0, 128, 128, 128, 255);
      final eight = ImagePosterize.apply(gray, levels: 8);
      expect(eight.getPixel(0, 0).r, 146);

      final sourcePixel = sampleImage().getPixel(0, 0);
      expect([sourcePixel.r, sourcePixel.g, sourcePixel.b], [100, 200, 50]);
    });

    test('encodes posterized bytes and validates parameters', () {
      final source = Uint8List.fromList(img.encodePng(sampleImage()));
      final png = ImagePosterize.applyBytes(source, levels: 3);
      final decodedPng = img.decodeImage(png);
      expect(decodedPng, isNotNull);
      expect(decodedPng!.width, 2);

      final jpg = ImagePosterize.applyBytes(
        source,
        levels: 3,
        outputFormat: 'jpg',
        jpegQuality: 88,
      );
      expect(img.decodeImage(jpg), isNotNull);

      expect(
        () => ImagePosterize.apply(sampleImage(), levels: 1),
        throwsArgumentError,
      );
      expect(
        () => ImagePosterize.apply(sampleImage(), levels: 65),
        throwsArgumentError,
      );
      expect(
        () => ImagePosterize.applyBytes(source, levels: 1),
        throwsArgumentError,
      );
      expect(
        () => ImagePosterize.applyBytes(source, outputFormat: 'gif'),
        throwsArgumentError,
      );
      expect(
        () => ImagePosterize.applyBytes(
          source,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImagePosterize.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('JSON Flatten & Unflatten', () {
    test('flattens and unflattens nested JSON objects and arrays', () {
      const source =
          '{"user":{"name":"Ada","roles":["admin","dev"],'
          '"meta":{"active":true,"score":null}},'
          '"empty":{},"list":[]}';
      final decoded = jsonDecode(source);
      final flat = flattenJson(decoded);
      expect(flat, {
        'user.name': 'Ada',
        'user.roles.0': 'admin',
        'user.roles.1': 'dev',
        'user.meta.active': true,
        'user.meta.score': null,
        'empty': <String, dynamic>{},
        'list': <dynamic>[],
      });
      expect(unflattenJson(flat), decoded);
      expect(jsonDecode(flattenJsonText(source)), flat);
      expect(jsonDecode(unflattenJsonText(flattenJsonText(source))), decoded);

      final custom = flattenJson({
        'a': {'b': 1},
        'c': [10, 20],
      }, separator: '/');
      expect(custom, {'a/b': 1, 'c/0': 10, 'c/1': 20});
      expect(unflattenJson(custom, separator: '/'), {
        'a': {'b': 1},
        'c': [10, 20],
      });

      final doubleColon = flattenJson({
        'a': {'b': 1},
      }, separator: '::');
      expect(doubleColon, {'a::b': 1});
      expect(unflattenJson(doubleColon, separator: '::'), {
        'a': {'b': 1},
      });

      expect(flattenJson([1, 2]), {'0': 1, '1': 2});
      expect(unflattenJson({'0': 1, '1': 2}), [1, 2]);
      expect(flattenJson('x'), {'': 'x'});
      expect(unflattenJson({'': 'x'}), 'x');
      expect(flattenJson(<String, dynamic>{}), {'': <String, dynamic>{}});
      expect(unflattenJson({'': <String, dynamic>{}}), <String, dynamic>{});
      expect(unflattenJson({'2': 'b', '0': 'a'}), {'2': 'b', '0': 'a'});
    });

    test('rejects invalid flatten and unflatten input', () {
      expect(() => flattenJson({}, separator: ''), throwsArgumentError);
      expect(() => unflattenJson({}, separator: ''), throwsArgumentError);
      expect(() => unflattenJson({'a..b': 1}), throwsFormatException);
      expect(() => unflattenJson({'.a': 1}), throwsFormatException);
      expect(() => unflattenJson({'': 1, 'a': 2}), throwsFormatException);
      expect(() => unflattenJson({'a': 1, 'a.b': 2}), throwsFormatException);
      expect(() => unflattenJson({'a.b': 2, 'a': 1}), throwsFormatException);
      expect(() => unflattenJsonText('[1,2]'), throwsFormatException);
      expect(() => flattenJsonText('{invalid'), throwsFormatException);
    });
  });

  group('HOTP Generator', () {
    test('matches RFC 4226 SHA-1 test vectors', () {
      const secret = 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ';
      const expected = [
        '755224',
        '287082',
        '359152',
        '969429',
        '338314',
        '254676',
        '287922',
        '162583',
        '399871',
        '520489',
      ];
      for (var counter = 0; counter < expected.length; counter++) {
        expect(
          generateHotp(secret: secret, counter: counter),
          expected[counter],
        );
      }
      final eightDigits = generateHotp(secret: secret, counter: 0, digits: 8);
      expect(eightDigits.length, 8);
      expect(eightDigits, '84755224');
      final sha256Code = generateHotp(
        secret: secret,
        counter: 0,
        digits: 6,
        algorithm: HotpAlgorithm.sha256,
      );
      expect(sha256Code.length, 6);
      expect(sha256Code, isNot(expected.first));
      expect(HotpAlgorithm.values.map((value) => value.label).toList(), [
        'SHA-1',
        'SHA-256',
        'SHA-512',
      ]);

      expect(
        () => generateHotp(secret: secret, counter: -1),
        throwsArgumentError,
      );
      expect(
        () => generateHotp(secret: secret, counter: 0, digits: 5),
        throwsArgumentError,
      );
      expect(
        () => generateHotp(secret: secret, counter: 0, digits: 11),
        throwsArgumentError,
      );
      expect(() => generateHotp(secret: '', counter: 0), throwsFormatException);
      expect(
        () => generateHotp(secret: '!!!!', counter: 0),
        throwsFormatException,
      );
    });
  });

  group('Moon Phase Calculator', () {
    test('estimates phases and illumination for known dates', () {
      final reference = calculateMoonPhase(DateTime.utc(2000, 1, 6, 18, 14));
      expect(reference.phaseName, 'New Moon');
      expect(reference.illuminationPercent, closeTo(0, 0.01));
      expect(reference.ageDays, closeTo(0, 1e-6));
      expect(reference.daysUntilNewMoon, closeTo(0, 1e-6));
      expect(reference.daysUntilFullMoon, closeTo(synodicMonthDays / 2, 0.05));
      expect(reference.waxing, isTrue);
      expect(
        reference.nextNewMoon.millisecondsSinceEpoch,
        DateTime.utc(2000, 1, 6, 18, 14).millisecondsSinceEpoch,
      );

      final newMoon = calculateMoonPhase(DateTime.utc(2024, 4, 8, 18, 21));
      expect(newMoon.phaseName, 'New Moon');
      expect(newMoon.illuminationPercent, lessThan(1));
      expect(newMoon.daysUntilNewMoon, lessThan(1));

      final firstQuarter = calculateMoonPhase(
        DateTime.utc(2024, 4, 15, 19, 13),
      );
      expect(firstQuarter.phaseName, 'First Quarter');
      expect(firstQuarter.illuminationPercent, inInclusiveRange(35, 65));
      expect(firstQuarter.waxing, isTrue);
      expect(firstQuarter.daysUntilFullMoon, inInclusiveRange(0, 12));

      final fullMoon = calculateMoonPhase(DateTime.utc(2024, 4, 23, 23, 49));
      expect(fullMoon.phaseName, 'Full Moon');
      expect(fullMoon.illuminationPercent, greaterThan(99));
      expect(fullMoon.waxing, isFalse);
      expect(fullMoon.ageDays, inInclusiveRange(13, 17));
      expect(fullMoon.daysUntilFullMoon, inInclusiveRange(0, synodicMonthDays));
      expect(
        fullMoon.nextFullMoon.isAfter(DateTime.utc(2024, 4, 23, 23, 49)),
        isTrue,
      );
      expect(
        fullMoon.nextNewMoon.isAfter(DateTime.utc(2024, 4, 23, 23, 49)),
        isTrue,
      );
    });
  });

  group('Image Edge Detector', () {
    img.Image edgeTestImage() {
      final image = img.Image(width: 5, height: 5, numChannels: 4);
      for (var y = 0; y < 5; y++) {
        for (var x = 0; x < 5; x++) {
          final value = x < 2 ? 0 : 255;
          final alpha = x == 0 && y == 0 ? 128 : 255;
          image.setPixelRgba(x, y, value, value, value, alpha);
        }
      }
      return image;
    }

    test('detects edges with Sobel and preserves alpha', () {
      final image = edgeTestImage();
      final outline = ImageEdgeDetector.apply(
        image,
        style: ImageEdgeStyle.darkOutline,
        threshold: 0,
      );
      expect(outline.getPixel(0, 2).r, 0);
      expect(outline.getPixel(4, 2).r, 0);
      expect(outline.getPixel(2, 2).r, greaterThan(200));
      expect(outline.getPixel(0, 0).r, 0);
      expect(outline.getPixel(0, 0).a, 128);
      expect(outline.getPixel(2, 0).a, 255);

      final sketch = ImageEdgeDetector.apply(
        image,
        style: ImageEdgeStyle.sketch,
        threshold: 0,
      );
      expect(sketch.getPixel(0, 2).r, 255);
      expect(sketch.getPixel(4, 2).r, 255);
      expect(sketch.getPixel(2, 2).r, lessThan(55));

      final uniform = img.Image(width: 3, height: 3, numChannels: 4);
      img.fill(uniform, color: img.ColorRgba8(100, 100, 100, 255));
      final uniformOutline = ImageEdgeDetector.apply(
        uniform,
        style: ImageEdgeStyle.darkOutline,
      );
      expect(uniformOutline.getPixel(1, 1).r, 0);
      final uniformSketch = ImageEdgeDetector.apply(
        uniform,
        style: ImageEdgeStyle.sketch,
      );
      expect(uniformSketch.getPixel(1, 1).r, 255);
    });

    test('encodes edge bytes and validates options', () {
      final source = Uint8List.fromList(img.encodePng(edgeTestImage()));
      final png = ImageEdgeDetector.applyBytes(source);
      final decodedPng = img.decodeImage(png);
      expect(decodedPng, isNotNull);
      expect(decodedPng!.width, 5);
      final jpg = ImageEdgeDetector.applyBytes(
        source,
        style: ImageEdgeStyle.darkOutline,
        outputFormat: 'jpg',
        jpegQuality: 85,
      );
      expect(img.decodeImage(jpg), isNotNull);

      expect(
        () => ImageEdgeDetector.apply(edgeTestImage(), threshold: -1),
        throwsArgumentError,
      );
      expect(
        () => ImageEdgeDetector.apply(edgeTestImage(), threshold: 256),
        throwsArgumentError,
      );
      expect(
        () => ImageEdgeDetector.applyBytes(source, outputFormat: 'gif'),
        throwsArgumentError,
      );
      expect(
        () => ImageEdgeDetector.applyBytes(
          source,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageEdgeDetector.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('JSON Deep Merge', () {
    test('merges nested objects and applies array strategies', () {
      expect(
        deepMergeJson(
          {
            'a': 1,
            'b': {'c': 2, 'd': 3},
          },
          {
            'b': {'d': 4, 'e': 5},
            'f': 6,
          },
        ),
        {
          'a': 1,
          'b': {'c': 2, 'd': 4, 'e': 5},
          'f': 6,
        },
      );
      final base = {
        'arr': [
          {'x': 1},
          {'y': 2},
          3,
        ],
      };
      final override = {
        'arr': [
          {'z': 9},
          4,
        ],
      };
      expect(
        deepMergeJson(
          base,
          override,
          arrayStrategy: JsonMergeArrayStrategy.replace,
        ),
        {
          'arr': [
            {'z': 9},
            4,
          ],
        },
      );
      expect(
        deepMergeJson(
          base,
          override,
          arrayStrategy: JsonMergeArrayStrategy.concat,
        ),
        {
          'arr': [
            {'x': 1},
            {'y': 2},
            3,
            {'z': 9},
            4,
          ],
        },
      );
      expect(
        deepMergeJson(
          base,
          override,
          arrayStrategy: JsonMergeArrayStrategy.mergeByIndex,
        ),
        {
          'arr': [
            {'x': 1, 'z': 9},
            4,
            3,
          ],
        },
      );
      expect(deepMergeJson({'a': 1, 'b': 2}, {'a': null}), {'a': null, 'b': 2});
      expect(
        deepMergeJson(
          {
            'a': [1, 2],
          },
          {
            'a': {'x': 1},
          },
        ),
        {
          'a': {'x': 1},
        },
      );
      expect(
        deepMergeJson(
          {
            'a': {'x': 1},
          },
          {
            'a': [1],
          },
        ),
        {
          'a': [1],
        },
      );
      expect(deepMergeJson({'a': 1}, {'b': 2}), {'a': 1, 'b': 2});
      expect(
        deepMergeJson(
          [1, 2],
          [3],
          arrayStrategy: JsonMergeArrayStrategy.mergeByIndex,
        ),
        [3, 2],
      );
      expect(
        deepMergeJson([1], [2], arrayStrategy: JsonMergeArrayStrategy.concat),
        [1, 2],
      );
      expect(
        jsonDecode(mergeJsonText('{"a":1,"b":{"c":2}}', '{"b":{"d":3}}')),
        {
          'a': 1,
          'b': {'c': 2, 'd': 3},
        },
      );
      expect(() => mergeJsonText('{bad', '{}'), throwsFormatException);
    });
  });

  group('Markdown Table Formatter', () {
    test('aligns columns and preserves or overrides alignment', () {
      const input =
          'Name|Score|Notes\n'
          '---|:---:|---:\n'
          'Alice|92|top\n'
          'Bob|7|long note';
      final formatted = formatMarkdownTable(input);
      expect(
        formatted,
        '| Name  | Score | Notes     |\n'
        '| ----- | :---: | --------: |\n'
        '| Alice | 92    | top       |\n'
        '| Bob   | 7     | long note |',
      );

      final rightAligned = formatMarkdownTable(
        input,
        alignment: MarkdownTableAlignment.right,
      );
      final rightSeparator = rightAligned.split('\n')[1];
      expect(rightSeparator, '| ----: | ----: | --------: |');
      final centerAligned = formatMarkdownTable(
        input,
        alignment: MarkdownTableAlignment.center,
      );
      expect(centerAligned.split('\n')[1], '| :---: | :---: | :-------: |');
      final leftAligned = formatMarkdownTable(
        input,
        alignment: MarkdownTableAlignment.left,
      );
      expect(leftAligned.split('\n')[1], '| :---- | :---- | :-------- |');

      const escaped =
          '| a \\| b | c |\n'
          '| --- | --- |\n'
          '| 1 | 2 |';
      final escapedFormatted = formatMarkdownTable(escaped);
      expect(escapedFormatted.split('\n').first, '| a \\| b | c   |');
      expect(escapedFormatted.split('\n').length, 3);

      const padded =
          '|a|b|c|\n'
          '|---|---|---|\n'
          '|1|2|';
      final paddedFormatted = formatMarkdownTable(padded);
      expect(paddedFormatted.split('\n').length, 3);
      expect(paddedFormatted.contains('| 1   | 2   |     |'), isTrue);
    });

    test('rejects malformed Markdown tables', () {
      expect(() => formatMarkdownTable(''), throwsFormatException);
      expect(() => formatMarkdownTable('| a | b |'), throwsFormatException);
      expect(
        () => formatMarkdownTable('not a table\nstill not'),
        throwsFormatException,
      );
      expect(
        () => formatMarkdownTable('| a | b |\n| --- | abc |'),
        throwsFormatException,
      );
      expect(
        () => formatMarkdownTable('| a | b |\n| --- |'),
        throwsFormatException,
      );
    });
  });

  group('Image Hue Shift', () {
    img.Image solidPixel(int r, int g, int b, {int alpha = 255}) {
      final image = img.Image(width: 1, height: 1, numChannels: 4);
      image.setPixelRgba(0, 0, r, g, b, alpha);
      return image;
    }

    test('rotates hue through primary and secondary colors', () {
      final redToGreen = ImageHueShift.apply(
        solidPixel(255, 0, 0),
        degrees: 120,
      ).getPixel(0, 0);
      expect(
        [redToGreen.r, redToGreen.g, redToGreen.b, redToGreen.a],
        [0, 255, 0, 255],
      );

      final greenToBlue = ImageHueShift.apply(
        solidPixel(0, 255, 0),
        degrees: 120,
      ).getPixel(0, 0);
      expect([greenToBlue.r, greenToBlue.g, greenToBlue.b], [0, 0, 255]);

      final blueToRed = ImageHueShift.apply(
        solidPixel(0, 0, 255),
        degrees: 120,
      ).getPixel(0, 0);
      expect([blueToRed.r, blueToRed.g, blueToRed.b], [255, 0, 0]);

      final redToCyan = ImageHueShift.apply(
        solidPixel(255, 0, 0),
        degrees: 180,
      ).getPixel(0, 0);
      expect([redToCyan.r, redToCyan.g, redToCyan.b], [0, 255, 255]);

      final redToBlue = ImageHueShift.apply(
        solidPixel(255, 0, 0),
        degrees: -120,
      ).getPixel(0, 0);
      expect([redToBlue.r, redToBlue.g, redToBlue.b], [0, 0, 255]);

      final gray = ImageHueShift.apply(
        solidPixel(128, 128, 128, alpha: 77),
        degrees: 90,
      ).getPixel(0, 0);
      expect([gray.r, gray.g, gray.b, gray.a], [128, 128, 128, 77]);

      final alphaPixel = ImageHueShift.apply(
        solidPixel(255, 0, 0, alpha: 88),
        degrees: 120,
      ).getPixel(0, 0);
      expect(alphaPixel.a, 88);

      final unchanged = ImageHueShift.apply(
        solidPixel(10, 20, 30),
        degrees: 360,
      ).getPixel(0, 0);
      expect([unchanged.r, unchanged.g, unchanged.b], [10, 20, 30]);
    });

    test('encodes hue-shifted bytes and validates options', () {
      final source = Uint8List.fromList(img.encodePng(solidPixel(255, 0, 0)));
      final png = ImageHueShift.applyBytes(source, degrees: 120);
      final decodedPng = img.decodeImage(png);
      expect(decodedPng, isNotNull);
      final pixel = decodedPng!.getPixel(0, 0);
      expect([pixel.r, pixel.g, pixel.b], [0, 255, 0]);

      final jpg = ImageHueShift.applyBytes(
        source,
        degrees: 120,
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      expect(img.decodeImage(jpg), isNotNull);

      expect(
        () => ImageHueShift.apply(solidPixel(255, 0, 0), degrees: double.nan),
        throwsArgumentError,
      );
      expect(
        () => ImageHueShift.apply(
          solidPixel(255, 0, 0),
          degrees: double.infinity,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageHueShift.applyBytes(source, degrees: double.nan),
        throwsArgumentError,
      );
      expect(
        () => ImageHueShift.applyBytes(source, outputFormat: 'gif'),
        throwsArgumentError,
      );
      expect(
        () => ImageHueShift.applyBytes(
          source,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageHueShift.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('PPI Calculator', () {
    test('calculates screen PPI and print sizes', () {
      expect(aspectRatioLabel(1920, 1080), '16:9');
      expect(aspectRatioLabel(1000, 1000), '1:1');
      expect(aspectRatioLabel(100, 50), '2:1');

      final info = calculatePpi(
        widthPx: 1920,
        heightPx: 1080,
        diagonalInches: 24,
      );
      final expectedPpi = math.sqrt(1920 * 1920 + 1080 * 1080) / 24;
      expect(info.ppi, closeTo(expectedPpi, 1e-9));
      expect(info.megapixels, closeTo(2.0736, 1e-9));
      expect(info.aspectRatio, '16:9');
      expect(info.widthInches, closeTo(1920 / expectedPpi, 1e-9));
      expect(info.heightInches, closeTo(1080 / expectedPpi, 1e-9));
      expect(info.widthCm, closeTo(info.widthInches * 2.54, 1e-9));
      expect(info.heightCm, closeTo(info.heightInches * 2.54, 1e-9));

      final print = calculatePrintSize(widthPx: 3000, heightPx: 2000, ppi: 300);
      expect(print.widthInches, closeTo(10, 1e-9));
      expect(print.heightInches, closeTo(6.6666666667, 1e-6));
      expect(print.widthCm, closeTo(25.4, 1e-9));
      expect(print.heightCm, closeTo(16.9333333333, 1e-6));
      expect(print.megapixels, closeTo(6, 1e-9));
      expect(print.aspectRatio, '3:2');

      expect(
        () => calculatePpi(widthPx: 0, heightPx: 1080, diagonalInches: 24),
        throwsArgumentError,
      );
      expect(
        () => calculatePpi(widthPx: 1920, heightPx: -1, diagonalInches: 24),
        throwsArgumentError,
      );
      expect(
        () => calculatePpi(widthPx: 1920, heightPx: 1080, diagonalInches: 0),
        throwsArgumentError,
      );
      expect(
        () => calculatePpi(
          widthPx: 1920,
          heightPx: 1080,
          diagonalInches: double.nan,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculatePrintSize(widthPx: 100, heightPx: 100, ppi: 0),
        throwsArgumentError,
      );
      expect(
        () => calculatePrintSize(
          widthPx: 100,
          heightPx: 100,
          ppi: double.infinity,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculatePrintSize(widthPx: 0, heightPx: 100, ppi: 96),
        throwsArgumentError,
      );
      expect(() => aspectRatioLabel(0, 10), throwsArgumentError);
    });
  });

  group('CSV Transpose', () {
    test('transposes rows and columns with ragged and quoted fields', () {
      expect(transposeCsv('a,b,c\n1,2,3'), 'a,1\nb,2\nc,3');
      expect(transposeCsv('a,b\n1\n2,3,4'), 'a,1,2\nb,,3\n,,4');
      expect(
        transposeCsv('name,note\nAlice,"hello, world"'),
        'name,Alice\nnote,"hello, world"',
      );
      expect(transposeCsv('a;"b;c"\n1;2', delimiter: ';'), 'a;1\n"b;c";2');
      expect(transposeCsv('a,b\n'), 'a\nb');
      expect(transposeCsv('hello'), 'hello');
      expect(() => transposeCsv(''), throwsFormatException);
      expect(() => transposeCsv('   '), throwsFormatException);
      expect(() => transposeCsv('a,b\n"unterminated'), throwsFormatException);
      expect(() => transposeCsv('a,b', delimiter: 'ab'), throwsArgumentError);
    });
  });

  group('Image Threshold', () {
    img.Image thresholdSample() {
      final image = img.Image(width: 2, height: 2, numChannels: 4);
      image.setPixelRgba(0, 0, 0, 0, 0, 128);
      image.setPixelRgba(1, 0, 255, 255, 255, 255);
      image.setPixelRgba(0, 1, 255, 0, 0, 255);
      image.setPixelRgba(1, 1, 128, 128, 128, 255);
      return image;
    }

    test('thresholds luminance and preserves alpha', () {
      final result = ImageThreshold.apply(thresholdSample(), threshold: 128);
      final black = result.getPixel(0, 0);
      expect([black.r, black.g, black.b, black.a], [0, 0, 0, 128]);
      final white = result.getPixel(1, 0);
      expect([white.r, white.g, white.b], [255, 255, 255]);
      final red = result.getPixel(0, 1);
      expect([red.r, red.g, red.b], [0, 0, 0]);
      final gray = result.getPixel(1, 1);
      expect([gray.r, gray.g, gray.b], [255, 255, 255]);

      final lowerRed = ImageThreshold.apply(
        thresholdSample(),
        threshold: 76,
      ).getPixel(0, 1);
      expect(lowerRed.r, 255);
      final higherGray = ImageThreshold.apply(
        thresholdSample(),
        threshold: 129,
      ).getPixel(1, 1);
      expect(higherGray.r, 0);

      final inverted = ImageThreshold.apply(
        thresholdSample(),
        threshold: 128,
        invert: true,
      );
      expect(inverted.getPixel(0, 0).r, 255);
      expect(inverted.getPixel(1, 0).r, 0);
      expect(inverted.getPixel(0, 1).r, 255);
      expect(inverted.getPixel(0, 0).a, 128);
    });

    test('encodes thresholded bytes and validates options', () {
      final source = Uint8List.fromList(img.encodePng(thresholdSample()));
      final png = ImageThreshold.applyBytes(source, threshold: 100);
      final decodedPng = img.decodeImage(png);
      expect(decodedPng, isNotNull);
      expect(decodedPng!.width, 2);
      final jpg = ImageThreshold.applyBytes(
        source,
        outputFormat: 'jpg',
        jpegQuality: 85,
      );
      expect(img.decodeImage(jpg), isNotNull);

      expect(
        () => ImageThreshold.apply(thresholdSample(), threshold: -1),
        throwsArgumentError,
      );
      expect(
        () => ImageThreshold.apply(thresholdSample(), threshold: 256),
        throwsArgumentError,
      );
      expect(
        () => ImageThreshold.applyBytes(source, outputFormat: 'gif'),
        throwsArgumentError,
      );
      expect(
        () => ImageThreshold.applyBytes(
          source,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageThreshold.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('HMAC Calculator', () {
    test('matches RFC 4231 HMAC reference vectors', () {
      final key = List<int>.filled(20, 0x0b);
      final message = utf8.encode('Hi There');
      expect(
        encodeBytesHex(
          computeHmacBytes(
            key: key,
            message: message,
            algorithm: HmacAlgorithm.sha1,
          ),
        ),
        'b617318655057264e28bc0b6fb378c8ef146be00',
      );
      expect(
        encodeBytesHex(
          computeHmacBytes(
            key: key,
            message: message,
            algorithm: HmacAlgorithm.sha256,
          ),
        ),
        'b0344c61d8db38535ca8afceaf0bf12b'
        '881dc200c9833da726e9376c2e32cff7',
      );
      expect(
        encodeBytesHex(
          computeHmacBytes(
            key: key,
            message: message,
            algorithm: HmacAlgorithm.sha384,
          ),
        ),
        'afd03944d84895626b0825f4ab46907f'
        '15f9dadbe4101ec682aa034c7cebc59c'
        'faea9ea9076ede7f4af152e8b2fa9cb6',
      );
      expect(
        encodeBytesHex(
          computeHmacBytes(
            key: key,
            message: message,
            algorithm: HmacAlgorithm.sha512,
          ),
        ),
        '87aa7cdea5ef619d4ff0b4241a1d6cb0'
        '2379f4e2ce4ec2787ad0b30545e17cde'
        'daa833b7d6b8a702038b274eaea3f4e4'
        'be9d914eeb61f1702e696c203a126854',
      );

      final jefeKey = utf8.encode('Jefe');
      final jefeMessage = utf8.encode('what do ya want for nothing?');
      final sha256 = computeHmacBytes(
        key: jefeKey,
        message: jefeMessage,
        algorithm: HmacAlgorithm.sha256,
      );
      expect(
        encodeBytesHex(sha256),
        '5bdcc146bf60754e6a042426089575c7'
        '5a003f089d2739839dec58b964ec3843',
      );
      expect(
        base64.encode(sha256),
        'W9zBRr9gdU5qBCQmCJV1x1oAPwidJzmDnexYuWTsOEM=',
      );
      expect(
        encodeBytesHex(
          computeHmacBytes(
            key: jefeKey,
            message: jefeMessage,
            algorithm: HmacAlgorithm.sha1,
          ),
        ),
        'effcdf6ae5eb2fa2d27416d5f184df9c259a7c79',
      );
      expect(
        encodeBytesHex(
          computeHmacBytes(
            key: key,
            message: message,
            algorithm: HmacAlgorithm.sha384,
          ),
        ).length,
        96,
      );
      expect(HmacAlgorithm.values.map((value) => value.label).toList(), [
        'SHA-1',
        'SHA-256',
        'SHA-384',
        'SHA-512',
      ]);

      expect(
        computeHmacBytes(
          key: key,
          message: const [],
          algorithm: HmacAlgorithm.sha1,
        ).length,
        20,
      );
      expect(
        computeHmacBytes(
          key: key,
          message: const [],
          algorithm: HmacAlgorithm.sha512,
        ).length,
        64,
      );
      expect(
        () => computeHmacBytes(key: const [], message: message),
        throwsArgumentError,
      );
    });
  });

  group('JSON Patch Applier', () {
    test('applies RFC 6902 add, remove, replace, move, copy, and test', () {
      expect(
        applyJsonPatch(
          {'foo': 'bar'},
          [
            {'op': 'add', 'path': '/baz', 'value': 'qux'},
          ],
        ),
        {'foo': 'bar', 'baz': 'qux'},
      );
      expect(
        applyJsonPatch(
          {'foo': 'bar', 'baz': 'qux'},
          [
            {'op': 'replace', 'path': '/foo', 'value': 'boo'},
          ],
        ),
        {'foo': 'boo', 'baz': 'qux'},
      );
      expect(
        applyJsonPatch(
          {'foo': 'bar', 'baz': 'qux'},
          [
            {'op': 'remove', 'path': '/baz'},
          ],
        ),
        {'foo': 'bar'},
      );
      expect(
        applyJsonPatch(
          {
            'foo': ['bar', 'baz'],
          },
          [
            {'op': 'add', 'path': '/foo/1', 'value': 'qux'},
          ],
        ),
        {
          'foo': ['bar', 'qux', 'baz'],
        },
      );
      expect(
        applyJsonPatch(
          {
            'foo': ['bar', 'baz'],
          },
          [
            {'op': 'add', 'path': '/foo/-', 'value': 'end'},
          ],
        ),
        {
          'foo': ['bar', 'baz', 'end'],
        },
      );
      expect(
        applyJsonPatch(
          {
            'foo': ['bar', 'baz'],
          },
          [
            {'op': 'remove', 'path': '/foo/0'},
          ],
        ),
        {
          'foo': ['baz'],
        },
      );
      expect(
        applyJsonPatch(
          {
            'foo': {'bar': 'baz', 'waldo': 'fred'},
            'qux': {'corge': 'grault'},
          },
          [
            {'op': 'move', 'from': '/foo/waldo', 'path': '/qux/thud'},
          ],
        ),
        {
          'foo': {'bar': 'baz'},
          'qux': {'corge': 'grault', 'thud': 'fred'},
        },
      );
      expect(
        applyJsonPatch(
          {
            'foo': {'bar': 'baz'},
          },
          [
            {'op': 'copy', 'from': '/foo/bar', 'path': '/baz'},
          ],
        ),
        {
          'foo': {'bar': 'baz'},
          'baz': 'baz',
        },
      );
      expect(
        applyJsonPatch(
          {'baz': 'qux'},
          [
            {'op': 'test', 'path': '/baz', 'value': 'qux'},
          ],
        ),
        {'baz': 'qux'},
      );
      expect(
        applyJsonPatch(
          {
            'foo/bar': 'baz',
            'm~n': 1,
            'arr': [10, 20],
          },
          [
            {'op': 'replace', 'path': '/foo~1bar', 'value': 'x'},
            {'op': 'replace', 'path': '/m~0n', 'value': 2},
            {'op': 'test', 'path': '/arr/1', 'value': 20},
          ],
        ),
        {
          'foo/bar': 'x',
          'm~n': 2,
          'arr': [10, 20],
        },
      );
      expect(
        applyJsonPatch(
          {'a': 1, 'b': <String, dynamic>{}},
          [
            {
              'op': 'add',
              'path': '/b/c',
              'value': [1, 2],
            },
            {'op': 'replace', 'path': '/b/c/0', 'value': 9},
          ],
        ),
        {
          'a': 1,
          'b': {
            'c': [9, 2],
          },
        },
      );
      expect(
        applyJsonPatch(1, [
          {
            'op': 'replace',
            'path': '',
            'value': {'a': 1},
          },
        ]),
        {'a': 1},
      );
      expect(
        applyJsonPatch(
          {'a': 1},
          [
            {
              'op': 'test',
              'path': '',
              'value': {'a': 1},
            },
          ],
        ),
        {'a': 1},
      );
      expect(
        jsonDecode(
          applyJsonPatchText(
            '{"foo":"bar"}',
            '[{"op":"add","path":"/baz","value":"qux"}]',
          ),
        ),
        {'foo': 'bar', 'baz': 'qux'},
      );
    });

    test('rejects invalid patches and failed test operations', () {
      expect(() => applyJsonPatchText('{}', '{}'), throwsFormatException);
      expect(() => applyJsonPatchText('{bad', '[]'), throwsFormatException);
      expect(() => applyJsonPatch({}, [1]), throwsFormatException);
      expect(
        () => applyJsonPatch({}, [
          {'path': '/a'},
        ]),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch({}, [
          {'op': 'add'},
        ]),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch({}, [
          {'op': 'add', 'path': '/a'},
        ]),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch({}, [
          {'op': 'replace', 'path': '/a'},
        ]),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch(
          {'a': 1},
          [
            {'op': 'move', 'path': '/b'},
          ],
        ),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch(
          {'a': 1},
          [
            {'op': 'copy', 'path': '/b'},
          ],
        ),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch({}, [
          {'op': 'upsert', 'path': '/a', 'value': 1},
        ]),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch({}, [
          {'op': 'add', 'path': 'a', 'value': 1},
        ]),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch({}, [
          {'op': 'add', 'path': '/a~2', 'value': 1},
        ]),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch(
          {'a': 1},
          [
            {'op': 'replace', 'path': '/b', 'value': 2},
          ],
        ),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch(
          {'a': 1},
          [
            {'op': 'remove', 'path': '/b'},
          ],
        ),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch(
          {
            'a': [1],
          },
          [
            {'op': 'add', 'path': '/a/5', 'value': 2},
          ],
        ),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch(
          {
            'a': [1],
          },
          [
            {'op': 'replace', 'path': '/a/-', 'value': 2},
          ],
        ),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch(
          {
            'a': [1],
          },
          [
            {'op': 'remove', 'path': '/a/1'},
          ],
        ),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch(
          {
            'a': [1],
          },
          [
            {'op': 'add', 'path': '/a/x', 'value': 2},
          ],
        ),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch(
          {'a': 1},
          [
            {'op': 'remove', 'path': ''},
          ],
        ),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch(
          {
            'a': {'b': 1},
          },
          [
            {'op': 'move', 'from': '/a', 'path': '/a/c'},
          ],
        ),
        throwsFormatException,
      );
      expect(
        () => applyJsonPatch(
          {'a': 1},
          [
            {'op': 'test', 'path': '/a', 'value': 2},
          ],
        ),
        throwsFormatException,
      );
    });
  });

  group('Sleep Cycle Calculator', () {
    test('computes bedtimes and wake times around cycles', () {
      final wake = DateTime(2026, 1, 2, 7, 0);
      final bedtimes = bedtimesForWakeTime(wake, cycles: const [6, 5, 1]);
      expect(bedtimes, hasLength(3));
      expect(bedtimes[0].time, DateTime(2026, 1, 1, 21, 45));
      expect(bedtimes[0].sleepMinutes, 540);
      expect(bedtimes[0].sleepLabel, '9h');
      expect(bedtimes[1].time, DateTime(2026, 1, 1, 23, 15));
      expect(bedtimes[1].sleepLabel, '7.5h');
      expect(bedtimes[2].time, DateTime(2026, 1, 2, 5, 15));
      expect(bedtimes[2].sleepLabel, '1.5h');

      final bedtime = DateTime(2026, 1, 2, 23, 0);
      final wakes = wakeTimesForBedtime(bedtime, cycles: const [6, 5, 1]);
      expect(wakes[0].time, DateTime(2026, 1, 3, 8, 15));
      expect(wakes[1].time, DateTime(2026, 1, 3, 6, 45));
      expect(wakes[2].time, DateTime(2026, 1, 3, 0, 45));

      final noFallAsleep = bedtimesForWakeTime(
        DateTime(2026, 1, 2, 7, 0),
        cycles: const [1],
        fallAsleepMinutes: 0,
      );
      expect(noFallAsleep.single.time, DateTime(2026, 1, 2, 5, 30));
      expect(defaultSleepCycles, [6, 5, 4, 3, 2, 1]);
      expect(sleepCycleMinutes, 90);

      expect(
        () => bedtimesForWakeTime(wake, fallAsleepMinutes: -1),
        throwsArgumentError,
      );
      expect(
        () => wakeTimesForBedtime(bedtime, fallAsleepMinutes: 121),
        throwsArgumentError,
      );
      expect(
        () => bedtimesForWakeTime(wake, cycles: const []),
        throwsArgumentError,
      );
      expect(
        () => wakeTimesForBedtime(bedtime, cycles: const [0]),
        throwsArgumentError,
      );
      expect(
        () => bedtimesForWakeTime(wake, cycles: const [13]),
        throwsArgumentError,
      );
    });
  });

  group('Cooking Measurement Converter', () {
    test('converts ingredient-aware volume and weight units', () {
      expect(
        convertCookingAmount(
          value: 1,
          fromUnitId: 'cup',
          toUnitId: 'g',
          ingredientId: 'flour',
        ),
        closeTo(125.391765345, 1e-6),
      );
      expect(
        convertCookingAmount(
          value: 100,
          fromUnitId: 'g',
          toUnitId: 'ml',
          ingredientId: 'flour',
        ),
        closeTo(188.679245283, 1e-6),
      );
      expect(
        convertCookingAmount(
          value: 1,
          fromUnitId: 'cup',
          toUnitId: 'ml',
          ingredientId: 'water',
        ),
        closeTo(236.5882365, 1e-6),
      );
      expect(
        convertCookingAmount(
          value: 1,
          fromUnitId: 'cup',
          toUnitId: 'g',
          ingredientId: 'milk',
        ),
        closeTo(236.5882365 * 1.03, 1e-6),
      );
      expect(
        convertCookingAmount(
          value: 1,
          fromUnitId: 'tbsp',
          toUnitId: 'tsp',
          ingredientId: 'water',
        ),
        closeTo(3, 1e-9),
      );
      expect(
        convertCookingAmount(
          value: 1,
          fromUnitId: 'lb',
          toUnitId: 'oz',
          ingredientId: 'water',
        ),
        closeTo(16, 1e-9),
      );
      expect(
        convertCookingAmount(
          value: 1,
          fromUnitId: 'kg',
          toUnitId: 'g',
          ingredientId: 'water',
        ),
        closeTo(1000, 1e-9),
      );

      expect(formatCookingAmount(0), '0');
      expect(formatCookingAmount(125.0), '125');
      expect(formatCookingAmount(125.3918), '125.3918');
      expect(formatCookingAmount(-0.0000001), '0');
      expect(formatCookingAmount(0.00001), '0');

      expect(
        () => convertCookingAmount(
          value: double.nan,
          fromUnitId: 'cup',
          toUnitId: 'g',
          ingredientId: 'water',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertCookingAmount(
          value: double.infinity,
          fromUnitId: 'cup',
          toUnitId: 'g',
          ingredientId: 'water',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertCookingAmount(
          value: 1,
          fromUnitId: 'bucket',
          toUnitId: 'g',
          ingredientId: 'water',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertCookingAmount(
          value: 1,
          fromUnitId: 'cup',
          toUnitId: 'stone',
          ingredientId: 'water',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertCookingAmount(
          value: 1,
          fromUnitId: 'cup',
          toUnitId: 'g',
          ingredientId: 'unobtainium',
        ),
        throwsArgumentError,
      );
    });
  });

  group('Image Emboss', () {
    test('applies zero-sum emboss kernel and preserves alpha', () {
      final uniform = img.Image(width: 4, height: 3, numChannels: 4);
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 4; x++) {
          uniform.setPixelRgba(x, y, 200, 100, 50, 180);
        }
      }
      final uniformResult = ImageEmboss.apply(uniform);
      expect(uniformResult.width, 4);
      expect(uniformResult.height, 3);
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 4; x++) {
          final pixel = uniformResult.getPixel(x, y);
          expect(pixel.r, 128);
          expect(pixel.g, 128);
          expect(pixel.b, 128);
          expect(pixel.a, 180);
        }
      }
      expect(ImageEmboss.apply(uniform, offset: 60).getPixel(0, 0).r, 60);
      expect(ImageEmboss.apply(uniform, strength: 0).getPixel(1, 1).r, 128);
      expect(uniform.getPixel(0, 0).r, 200);

      final brightTopLeft = img.Image(width: 3, height: 3, numChannels: 4);
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 3; x++) {
          brightTopLeft.setPixelRgba(x, y, 0, 0, 0, 255);
        }
      }
      brightTopLeft.setPixelRgba(0, 0, 255, 255, 255, 255);
      expect(ImageEmboss.apply(brightTopLeft).getPixel(1, 1).r, lessThan(128));

      final brightBottomRight = img.Image(width: 3, height: 3, numChannels: 4);
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 3; x++) {
          brightBottomRight.setPixelRgba(x, y, 0, 0, 0, 255);
        }
      }
      brightBottomRight.setPixelRgba(2, 2, 255, 255, 255, 255);
      expect(
        ImageEmboss.apply(brightBottomRight).getPixel(1, 1).r,
        greaterThan(128),
      );

      expect(
        () => ImageEmboss.apply(uniform, strength: -0.1),
        throwsArgumentError,
      );
      expect(
        () => ImageEmboss.apply(uniform, strength: 5.1),
        throwsArgumentError,
      );
      expect(
        () => ImageEmboss.apply(uniform, strength: double.nan),
        throwsArgumentError,
      );
      expect(() => ImageEmboss.apply(uniform, offset: -1), throwsArgumentError);
      expect(
        () => ImageEmboss.apply(uniform, offset: 256),
        throwsArgumentError,
      );

      final png = ImageEmboss.applyBytes(
        Uint8List.fromList(img.encodePng(uniform)),
      );
      expect(img.decodePng(png)!.width, 4);
      final jpg = ImageEmboss.applyBytes(
        Uint8List.fromList(img.encodePng(uniform)),
        outputFormat: 'jpg',
        jpegQuality: 80,
      );
      expect(img.decodeJpg(jpg)!.width, 4);
      expect(
        () => ImageEmboss.applyBytes(
          Uint8List.fromList(img.encodePng(uniform)),
          outputFormat: 'webp',
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageEmboss.applyBytes(
          Uint8List.fromList(img.encodePng(uniform)),
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageEmboss.applyBytes(
          Uint8List.fromList(img.encodePng(uniform)),
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageEmboss.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(() => ImageEmboss.applyBytes(Uint8List(0)), throwsFormatException);
    });
  });

  group('Line Ending Converter', () {
    test('detects mixed line endings and converts between styles', () {
      const mixed = 'a\r\nb\nc\rd';
      final stats = analyzeLineEndings(mixed);
      expect(stats.crlfCount, 1);
      expect(stats.lfCount, 1);
      expect(stats.crCount, 1);
      expect(stats.totalLineEndings, 3);
      expect(stats.isMixed, isTrue);
      expect(stats.styleLabel, 'Mixed');

      expect(convertLineEndings(mixed, LineEndingStyle.lf), 'a\nb\nc\nd');
      expect(
        convertLineEndings(mixed, LineEndingStyle.crlf),
        'a\r\nb\r\nc\r\nd',
      );
      expect(convertLineEndings(mixed, LineEndingStyle.cr), 'a\rb\rc\rd');
      expect(
        convertLineEndings(mixed, LineEndingStyle.lf),
        convertLineEndings(
          convertLineEndings(mixed, LineEndingStyle.lf),
          LineEndingStyle.lf,
        ),
      );

      expect(
        convertLineEndings('no breaks', LineEndingStyle.crlf),
        'no breaks',
      );
      expect(analyzeLineEndings('').styleLabel, 'None');
      expect(analyzeLineEndings('a\r\nb\r\n').styleLabel, 'CRLF');
      expect(analyzeLineEndings('a\nb\n').styleLabel, 'LF');
      expect(analyzeLineEndings('a\rb\r').styleLabel, 'CR');
      expect(analyzeLineEndings('a\r\nb\r\n').isMixed, isFalse);
    });
  });

  group('Fuel Economy Converter', () {
    test('converts between metric and imperial fuel economy units', () {
      expect(
        convertFuelEconomy(value: 5, fromUnitId: 'l-100km', toUnitId: 'km-l'),
        closeTo(20, 1e-9),
      );
      expect(
        convertFuelEconomy(value: 1, fromUnitId: 'l-100km', toUnitId: 'mpg-us'),
        closeTo(235.214583333, 1e-6),
      );
      expect(
        convertFuelEconomy(value: 1, fromUnitId: 'l-100km', toUnitId: 'mpg-uk'),
        closeTo(282.480936332, 1e-6),
      );
      expect(
        convertFuelEconomy(value: 1, fromUnitId: 'l-100km', toUnitId: 'mi-l'),
        closeTo(62.137119224, 1e-6),
      );
      expect(
        convertFuelEconomy(value: 30, fromUnitId: 'mpg-us', toUnitId: 'km-l'),
        closeTo(12.754311223, 1e-6),
      );
      expect(
        convertFuelEconomy(
          value: 30,
          fromUnitId: 'mpg-us',
          toUnitId: 'l-100km',
        ),
        closeTo(7.840486111, 1e-6),
      );
      expect(
        convertFuelEconomy(value: 1, fromUnitId: 'mpg-uk', toUnitId: 'l-100km'),
        closeTo(282.480936332, 1e-6),
      );
      expect(
        convertFuelEconomy(value: 1, fromUnitId: 'mi-l', toUnitId: 'km-l'),
        closeTo(1.609344, 1e-9),
      );
      expect(
        convertFuelEconomy(value: 10, fromUnitId: 'km-l', toUnitId: 'mpg-us'),
        closeTo(23.521458333, 1e-6),
      );

      expect(formatFuelEconomy(20), '20');
      expect(formatFuelEconomy(235.214583333), '235.215');
      expect(formatFuelEconomy(7.840486111), '7.84');
      expect(formatFuelEconomy(-0.0000001), '0');
      expect(formatFuelEconomy(double.nan), '');
      expect(formatFuelEconomy(double.infinity), '');
      expect(fuelEconomyUnits, hasLength(5));

      expect(
        () => convertFuelEconomy(
          value: 0,
          fromUnitId: 'l-100km',
          toUnitId: 'mpg-us',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertFuelEconomy(
          value: -5,
          fromUnitId: 'l-100km',
          toUnitId: 'mpg-us',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertFuelEconomy(
          value: double.nan,
          fromUnitId: 'l-100km',
          toUnitId: 'mpg-us',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertFuelEconomy(
          value: double.infinity,
          fromUnitId: 'l-100km',
          toUnitId: 'mpg-us',
        ),
        throwsArgumentError,
      );
      expect(
        () =>
            convertFuelEconomy(value: 5, fromUnitId: 'bogus', toUnitId: 'km-l'),
        throwsArgumentError,
      );
      expect(
        () => convertFuelEconomy(
          value: 5,
          fromUnitId: 'l-100km',
          toUnitId: 'bogus',
        ),
        throwsArgumentError,
      );
    });
  });

  group('Bacon Cipher', () {
    test('encodes and decodes classic and 26-letter Bacon ciphers', () {
      expect(encodeBacon('HELLO'), 'aabbb aabaa ababa ababa abbab');
      expect(decodeBacon('AABBB\naabaa\tABABA ababa abbab'), 'HELLO');
      expect(encodeBacon('JIVE'), 'abaaa abaaa baabb aabaa');
      expect(decodeBacon(encodeBacon('JIVE')), 'IIUE');
      expect(
        encodeBacon('JIVE', alphabet: BaconAlphabet.full26),
        'abaab abaaa babab aabaa',
      );
      expect(
        decodeBacon('abaab abaaa babab aabaa', alphabet: BaconAlphabet.full26),
        'JIVE',
      );
      expect(encodeBacon('Hi, 123!'), 'aabbb abaaa');
      expect(encodeBacon('hello', separator: ''), 'aabbbaabaaababaababaabbab');
      expect(encodeBacon(''), '');
      expect(decodeBacon(''), '');
      expect(encodeBacon('AB', alphabet: BaconAlphabet.full26), 'aaaaa aaaab');
      expect(decodeBacon('aaaaa'), 'A');
      expect(decodeBacon('bbaaa', alphabet: BaconAlphabet.full26), 'Y');
      expect(() => decodeBacon('bbaaa'), throwsFormatException);
      expect(() => decodeBacon('bbbbb'), throwsFormatException);
      expect(() => decodeBacon('aaaa'), throwsFormatException);
      expect(() => decodeBacon('aaac aaaaa'), throwsFormatException);
      expect(() => encodeBacon('', separator: 'x'), returnsNormally);
    });
  });

  group('Image Dither', () {
    test('dithers images to black and white with modes and validation', () {
      final source = img.Image(width: 2, height: 1, numChannels: 4);
      source.setPixelRgba(0, 0, 0, 0, 0, 120);
      source.setPixelRgba(1, 0, 255, 255, 255, 180);
      final thresholded = ImageDither.apply(source, mode: DitherMode.threshold);
      expect(thresholded.getPixel(0, 0).r, 0);
      expect(thresholded.getPixel(0, 0).a, 120);
      expect(thresholded.getPixel(1, 0).r, 255);
      expect(thresholded.getPixel(1, 0).a, 180);
      expect(source.getPixel(0, 0).a, 120);

      final inverted = ImageDither.apply(
        source,
        mode: DitherMode.threshold,
        invert: true,
      );
      expect(inverted.getPixel(0, 0).r, 255);
      expect(inverted.getPixel(1, 0).r, 0);

      final midGray = img.Image(width: 1, height: 1, numChannels: 4);
      midGray.setPixelRgba(0, 0, 128, 128, 128, 255);
      expect(
        ImageDither.apply(
          midGray,
          mode: DitherMode.threshold,
          threshold: 0.6,
        ).getPixel(0, 0).r,
        0,
      );
      expect(
        ImageDither.apply(
          midGray,
          mode: DitherMode.threshold,
          threshold: 0.4,
        ).getPixel(0, 0).r,
        255,
      );

      final gradient = img.Image(width: 8, height: 8, numChannels: 4);
      for (var y = 0; y < 8; y++) {
        for (var x = 0; x < 8; x++) {
          final value = x * 32 + y * 4;
          gradient.setPixelRgba(x, y, value, value, value, 200);
        }
      }
      final fs = ImageDither.apply(gradient, mode: DitherMode.floydSteinberg);
      final fsValues = <int>{};
      for (var y = 0; y < 8; y++) {
        for (var x = 0; x < 8; x++) {
          final pixel = fs.getPixel(x, y);
          fsValues.add(pixel.r.toInt());
          expect(pixel.a, 200);
        }
      }
      expect(fsValues, {0, 255});
      expect(
        ImageDither.apply(gradient, mode: DitherMode.floydSteinberg),
        isNot(null),
      );

      final uniformMid = img.Image(width: 4, height: 4, numChannels: 4);
      for (var y = 0; y < 4; y++) {
        for (var x = 0; x < 4; x++) {
          uniformMid.setPixelRgba(x, y, 128, 128, 128, 255);
        }
      }
      final bayer = ImageDither.apply(uniformMid, mode: DitherMode.bayer4x4);
      var whiteCount = 0;
      for (var y = 0; y < 4; y++) {
        for (var x = 0; x < 4; x++) {
          if (bayer.getPixel(x, y).r.toInt() == 255) whiteCount++;
        }
      }
      expect(whiteCount, 8);

      expect(
        () => ImageDither.apply(midGray, threshold: -0.1),
        throwsArgumentError,
      );
      expect(
        () => ImageDither.apply(midGray, threshold: 1.1),
        throwsArgumentError,
      );
      expect(
        () => ImageDither.apply(midGray, threshold: double.nan),
        throwsArgumentError,
      );

      final pngBytes = Uint8List.fromList(img.encodePng(uniformMid));
      final png = ImageDither.applyBytes(pngBytes, mode: DitherMode.bayer4x4);
      expect(img.decodePng(png)!.width, 4);
      final jpg = ImageDither.applyBytes(
        pngBytes,
        mode: DitherMode.threshold,
        outputFormat: 'jpg',
        jpegQuality: 80,
      );
      expect(img.decodeJpg(jpg)!.width, 4);
      expect(
        () => ImageDither.applyBytes(pngBytes, outputFormat: 'webp'),
        throwsArgumentError,
      );
      expect(
        () => ImageDither.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageDither.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageDither.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(() => ImageDither.applyBytes(Uint8List(0)), throwsFormatException);
    });
  });

  group('Text Wrapper', () {
    test('wraps text with width, reflow, and long-word options', () {
      expect(
        wrapText('the quick brown fox jumps over the lazy dog', width: 10),
        'the quick\nbrown fox\njumps over\nthe lazy\ndog',
      );
      expect(
        wrapText('the quick brown fox jumps over the lazy dog', width: 20),
        'the quick brown fox\njumps over the lazy\ndog',
      );
      expect(
        wrapText('a supercalifragilistic b', width: 5),
        'a\nsupercalifragilistic\nb',
      );
      expect(
        wrapText('a supercalifragilistic b', width: 5, breakLongWords: true),
        'a\nsuper\ncalif\nragil\nistic\nb',
      );
      expect(wrapText('abcdef', width: 3, breakLongWords: true), 'abc\ndef');
      expect(wrapText('ab', width: 1, breakLongWords: true), 'a\nb');
      expect(
        wrapText('hello\nworld\n\nwrapped\nparagraph', width: 20),
        'hello world\n\nwrapped paragraph',
      );
      expect(
        wrapText('hello\nworld\n\nwrapped\nparagraph', width: 10),
        'hello\nworld\n\nwrapped\nparagraph',
      );
      expect(
        wrapText('hello\nworld', width: 80, reflow: false),
        'hello\nworld',
      );
      expect(wrapText('a\n\nb', width: 10, reflow: false), 'a\n\nb');
      expect(wrapText('a\r\nb\rc', width: 10), 'a b c');
      expect(wrapText('a\r\nb\rc', width: 10, reflow: false), 'a\nb\nc');
      expect(wrapText(''), '');
      expect(wrapText('   ', width: 10), '');

      expect(() => wrapText('abc', width: 0), throwsArgumentError);
      expect(() => wrapText('abc', width: 1001), throwsArgumentError);
    });
  });

  group('Text Cleaner', () {
    test('cleans whitespace, blank lines, and line endings', () {
      expect(cleanText(''), '');
      expect(
        cleanText('  Hello   world  \n\n\n  Next\t\tline  \n'),
        'Hello world\n\nNext line\n',
      );
      expect(cleanText('  a   b  ', trimLines: false), ' a b ');
      expect(cleanText('  a   b  ', collapseSpaces: false), 'a   b');
      expect(cleanText('a\n\n\nb', removeEmptyLines: true), 'a\nb');
      expect(cleanText('a\n\n\nb', collapseBlankLines: false), 'a\n\n\nb');
      expect(cleanText('a\n\nb\n\nc'), 'a\n\nb\n\nc');
      expect(cleanText('a\n\n\nb\n\n\nc'), 'a\n\nb\n\nc');
      expect(cleanText('a\r\nb\rc'), 'a\nb\nc');
      expect(cleanText('a\t\tb'), 'a b');
      expect(cleanText('  \n\t\n'), '');
      expect(
        cleanText('a\r\nb\rc', trimLines: false, collapseSpaces: false),
        'a\nb\nc',
      );
    });
  });

  group('APCA Contrast Calculator', () {
    test('computes APCA lightness contrast and guidance', () {
      const black = ColorValue(0, 0, 0);
      const white = ColorValue(255, 255, 255);
      expect(apcaLuminance(white), closeTo(1.0, 1e-6));
      expect(apcaContrast(black, white), closeTo(106.040673, 1e-5));
      expect(apcaContrast(white, black), closeTo(-107.884733, 1e-5));
      expect(
        apcaContrast(const ColorValue(119, 119, 119), white),
        closeTo(71.111103, 1e-5),
      );
      expect(
        apcaContrast(const ColorValue(128, 128, 128), white),
        closeTo(66.896103, 1e-5),
      );
      expect(
        apcaContrast(white, const ColorValue(128, 128, 128)),
        closeTo(-72.399994, 1e-5),
      );
      expect(
        apcaContrast(const ColorValue(255, 0, 0), white),
        closeTo(64.126215, 1e-5),
      );
      expect(
        apcaContrast(black, const ColorValue(255, 0, 0)),
        closeTo(39.95039, 1e-5),
      );
      expect(
        apcaContrast(const ColorValue(238, 238, 238), white),
        closeTo(7.567425, 1e-5),
      );
      expect(apcaContrast(white, white), 0);
      expect(apcaContrast(black, black), 0);

      expect(describeApca(0), 'Insufficient for readable text');
      expect(describeApca(-10), 'Insufficient for readable text');
      expect(describeApca(20), 'Spot-readable / non-text elements');
      expect(describeApca(40), 'Headline or large bold text');
      expect(describeApca(50), 'Large text or bold body text');
      expect(describeApca(65), 'Body text minimum');
      expect(describeApca(-80), 'Body text preferred');
      expect(describeApca(95), 'Very high contrast');

      expect(
        () => apcaLuminance(const ColorValue(-1, 0, 0)),
        throwsArgumentError,
      );
      expect(
        () => apcaLuminance(const ColorValue(0, 256, 0)),
        throwsArgumentError,
      );
      expect(
        () => apcaContrast(black, const ColorValue(0, 0, 300)),
        throwsArgumentError,
      );
    });
  });

  group('Julian Date Converter', () {
    test('converts between Gregorian dates and Julian Day numbers', () {
      expect(gregorianToJulianDayNumber(2000, 1, 1), 2451545);
      expect(gregorianToJulianDayNumber(1970, 1, 1), 2440588);
      expect(gregorianToJulianDayNumber(1858, 11, 17), 2400001);
      expect(julianDayFromDateTime(DateTime.utc(2000, 1, 1, 12)), 2451545.0);
      expect(julianDayFromDateTime(DateTime.utc(2000, 1, 1)), 2451544.5);
      expect(julianDayFromDateTime(DateTime.utc(1970, 1, 1)), 2440587.5);
      expect(julianDayFromDateTime(DateTime.utc(1858, 11, 17)), 2400000.5);
      expect(
        modifiedJulianDay(julianDayFromDateTime(DateTime.utc(1858, 11, 17))),
        closeTo(0, 1e-9),
      );
      expect(julianDayFromDateTime(DateTime(2000, 1, 1, 12)), 2451545.0);

      final epoch = julianDayToDateTime(2451545.0);
      expect(epoch.year, 2000);
      expect(epoch.month, 1);
      expect(epoch.day, 1);
      expect(epoch.hour, 12);
      expect(epoch.minute, 0);
      expect(epoch.second, 0);
      final midnight = julianDayToDateTime(2451544.5);
      expect(midnight.year, 2000);
      expect(midnight.month, 1);
      expect(midnight.day, 1);
      expect(midnight.hour, 0);
      final mjdEpoch = julianDayToDateTime(2400000.5);
      expect(mjdEpoch.year, 1858);
      expect(mjdEpoch.month, 11);
      expect(mjdEpoch.day, 17);

      for (final date in [
        DateTime.utc(2000, 1, 1, 12, 0, 0, 500),
        DateTime.utc(2024, 2, 29, 15, 30, 45, 250),
        DateTime.utc(1970, 1, 1),
        DateTime.utc(1999, 12, 31, 23, 59, 59),
      ]) {
        final back = julianDayToDateTime(julianDayFromDateTime(date));
        expect(back.year, date.year);
        expect(back.month, date.month);
        expect(back.day, date.day);
        expect(back.hour, date.hour);
        expect(back.minute, date.minute);
        expect(back.second, date.second);
        expect(back.millisecond, date.millisecond);
      }

      expect(() => gregorianToJulianDayNumber(2000, 0, 1), throwsArgumentError);
      expect(
        () => gregorianToJulianDayNumber(2000, 13, 1),
        throwsArgumentError,
      );
      expect(() => gregorianToJulianDayNumber(2000, 1, 0), throwsArgumentError);
      expect(
        () => gregorianToJulianDayNumber(2000, 2, 30),
        throwsArgumentError,
      );
      expect(
        () => gregorianToJulianDayNumber(2023, 2, 29),
        throwsArgumentError,
      );
      expect(() => julianDayToDateTime(double.nan), throwsArgumentError);
      expect(() => julianDayToDateTime(double.infinity), throwsArgumentError);
      expect(() => julianDayToDateTime(-1), throwsArgumentError);
      expect(() => julianDayToDateTime(1e9), throwsArgumentError);
      expect(() => modifiedJulianDay(double.nan), throwsArgumentError);
    });
  });

  group('Image Noise', () {
    test('adds deterministic Gaussian and salt-and-pepper noise', () {
      final source = img.Image(width: 16, height: 16, numChannels: 4);
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 16; x++) {
          source.setPixelRgba(x, y, 128, 128, 128, 200);
        }
      }
      final zero = ImageNoise.apply(source, strength: 0);
      expect(zero.getPixel(0, 0).r, 128);
      expect(zero.getPixel(15, 15).b, 128);
      expect(zero.getPixel(5, 5).a, 200);
      final zeroPepper = ImageNoise.apply(
        source,
        mode: NoiseMode.saltPepper,
        strength: 0,
      );
      expect(zeroPepper.getPixel(7, 7).r, 128);

      final first = ImageNoise.apply(source, strength: 0.3, seed: 7);
      final second = ImageNoise.apply(source, strength: 0.3, seed: 7);
      final other = ImageNoise.apply(source, strength: 0.3, seed: 8);
      var differsFromSource = false;
      var differsAcrossSeeds = false;
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 16; x++) {
          final a = first.getPixel(x, y);
          final b = second.getPixel(x, y);
          final c = other.getPixel(x, y);
          expect(a.r, b.r);
          expect(a.g, b.g);
          expect(a.b, b.b);
          expect(a.a, 200);
          expect(a.r, a.g);
          expect(a.g, a.b);
          if (a.r != 128) differsFromSource = true;
          if (a.r != c.r) differsAcrossSeeds = true;
        }
      }
      expect(differsFromSource, isTrue);
      expect(differsAcrossSeeds, isTrue);
      expect(source.getPixel(0, 0).r, 128);
      expect(source.getPixel(0, 0).a, 200);

      final colorNoise = ImageNoise.apply(
        source,
        strength: 0.5,
        monochrome: false,
        seed: 3,
      );
      var hasColorVariation = false;
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 16; x++) {
          final pixel = colorNoise.getPixel(x, y);
          if (pixel.r != pixel.g || pixel.g != pixel.b) {
            hasColorVariation = true;
          }
        }
      }
      expect(hasColorVariation, isTrue);

      final pepper = ImageNoise.apply(
        source,
        mode: NoiseMode.saltPepper,
        strength: 1,
        seed: 5,
      );
      final values = <int>{};
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 16; x++) {
          final pixel = pepper.getPixel(x, y);
          expect(pixel.r, pixel.g);
          expect(pixel.g, pixel.b);
          expect(pixel.r == 0 || pixel.r == 255, isTrue);
          expect(pixel.a, 200);
          values.add(pixel.r.toInt());
        }
      }
      expect(values, {0, 255});

      expect(
        () => ImageNoise.apply(source, strength: -0.1),
        throwsArgumentError,
      );
      expect(
        () => ImageNoise.apply(source, strength: 1.1),
        throwsArgumentError,
      );
      expect(
        () => ImageNoise.apply(source, strength: double.nan),
        throwsArgumentError,
      );

      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final png = ImageNoise.applyBytes(pngBytes, seed: 2);
      expect(img.decodePng(png)!.width, 16);
      final jpg = ImageNoise.applyBytes(
        pngBytes,
        mode: NoiseMode.saltPepper,
        strength: 0.2,
        outputFormat: 'jpg',
        jpegQuality: 80,
      );
      expect(img.decodeJpg(jpg)!.width, 16);
      expect(
        () => ImageNoise.applyBytes(pngBytes, outputFormat: 'webp'),
        throwsArgumentError,
      );
      expect(
        () => ImageNoise.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageNoise.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageNoise.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(() => ImageNoise.applyBytes(Uint8List(0)), throwsFormatException);
    });
  });

  group('Shamir Secret Sharing', () {
    test('splits and reconstructs secrets from any threshold subset', () {
      final shares = splitSecret(
        'hello',
        shares: 5,
        threshold: 3,
        random: math.Random(42),
      );
      expect(shares, hasLength(5));
      expect([for (final share in shares) share.x], [1, 2, 3, 4, 5]);
      expect(shares.every((share) => share.bytes.length == 5), isTrue);
      expect({for (final share in shares) share.encode()}.length, 5);
      expect(combineShares(shares.sublist(0, 3)), 'hello');
      expect(combineShares([shares[0], shares[2], shares[4]]), 'hello');
      expect(combineShares(shares), 'hello');

      final twoOfThree = splitSecret(
        'héllo 🌍',
        shares: 3,
        threshold: 2,
        random: math.Random(7),
      );
      expect(combineShares([twoOfThree[0], twoOfThree[2]]), 'héllo 🌍');
      expect(combineShares([twoOfThree[1], twoOfThree[2]]), 'héllo 🌍');

      String? recovered;
      try {
        recovered = combineShares(shares.sublist(0, 2));
      } on FormatException {
        recovered = null;
      }
      expect(recovered, isNot('hello'));

      final share = ShamirShare(1, const [0, 15, 255]);
      expect(share.encode(), '1:000fff');
      final decoded = ShamirShare.decode(' 1:000FFF ');
      expect(decoded.x, 1);
      expect(decoded.bytes, [0, 15, 255]);
      final parsed = parseShamirShares(
        '${shares[0].encode()}\n\n${shares[1].encode()}\n',
      );
      expect(parsed, hasLength(2));
      expect(parsed[0].x, 1);
      expect(parsed[1].x, 2);

      expect(
        () => splitSecret('', shares: 3, threshold: 2),
        throwsArgumentError,
      );
      expect(
        () => splitSecret('x', shares: 1, threshold: 1),
        throwsArgumentError,
      );
      expect(
        () => splitSecret('x', shares: 21, threshold: 2),
        throwsArgumentError,
      );
      expect(
        () => splitSecret('x', shares: 3, threshold: 1),
        throwsArgumentError,
      );
      expect(
        () => splitSecret('x', shares: 3, threshold: 4),
        throwsArgumentError,
      );
      expect(() => combineShares([]), throwsArgumentError);
      expect(() => combineShares([shares[0]]), throwsArgumentError);
      expect(
        () => combineShares([shares[0], shares[0], shares[1]]),
        throwsArgumentError,
      );
      expect(
        () => combineShares([
          ShamirShare(1, const [1]),
          ShamirShare(2, const [1, 2]),
        ]),
        throwsArgumentError,
      );
      expect(() => ShamirShare(0, const [1]), throwsArgumentError);
      expect(() => ShamirShare(256, const [1]), throwsArgumentError);
      expect(() => ShamirShare(1, const []), throwsArgumentError);
      expect(() => ShamirShare(1, const [256]), throwsArgumentError);
      expect(() => ShamirShare.decode(''), throwsFormatException);
      expect(() => ShamirShare.decode('abc'), throwsFormatException);
      expect(() => ShamirShare.decode('0:ff'), throwsFormatException);
      expect(() => ShamirShare.decode('256:ff'), throwsFormatException);
      expect(() => ShamirShare.decode('1:'), throwsFormatException);
      expect(() => ShamirShare.decode('1:abc'), throwsFormatException);
      expect(() => ShamirShare.decode('1:zz'), throwsFormatException);
      expect(() => parseShamirShares('\n  \n'), throwsFormatException);
    });
  });

  group('Gray Code Converter', () {
    test('converts binary and Gray code with preserved bit width', () {
      expect(binaryToGray('1011'), '1110');
      expect(grayToBinary('1110'), '1011');
      expect(binaryToGray('001011'), '001110');
      expect(grayToBinary('001110'), '001011');
      expect(binaryToGray('0000'), '0000');
      expect(grayToBinary('0000'), '0000');
      expect(binaryToGray('1'), '1');
      expect(grayToBinary('1'), '1');
      expect(binaryToGray('10000000'), '11000000');
      expect(grayToBinary('11000000'), '10000000');
      expect(binaryToGray(' 1011 '), '1110');

      expect(binaryToGrayInt(0), 0);
      expect(binaryToGrayInt(1), 1);
      expect(binaryToGrayInt(5), 7);
      expect(binaryToGrayInt(10), 15);
      expect(grayToBinaryInt(0), 0);
      expect(grayToBinaryInt(7), 5);
      expect(grayToBinaryInt(15), 10);
      for (var value = 0; value < 256; value++) {
        expect(grayToBinaryInt(binaryToGrayInt(value)), value);
      }

      expect(() => binaryToGray(''), throwsFormatException);
      expect(() => binaryToGray('102'), throwsFormatException);
      expect(() => binaryToGray('abc'), throwsFormatException);
      expect(() => grayToBinary('12'), throwsFormatException);
      expect(() => grayToBinary('  '), throwsFormatException);
      expect(() => binaryToGrayInt(-1), throwsArgumentError);
      expect(() => grayToBinaryInt(-1), throwsArgumentError);
    });
  });

  group('Image Bloom', () {
    test('adds a screen-blended glow around bright pixels', () {
      final source = img.Image(width: 5, height: 5, numChannels: 4);
      for (var y = 0; y < 5; y++) {
        for (var x = 0; x < 5; x++) {
          source.setPixelRgba(x, y, 0, 0, 0, 200);
        }
      }
      source.setPixelRgba(2, 2, 255, 255, 255, 180);

      final zero = ImageBloom.apply(source, intensity: 0);
      expect(zero.getPixel(2, 2).r, 255);
      expect(zero.getPixel(2, 1).r, 0);
      expect(zero.getPixel(2, 2).a, 180);
      expect(zero.getPixel(2, 1).a, 200);

      final bloomed = ImageBloom.apply(
        source,
        threshold: 0.5,
        radius: 1,
        intensity: 1,
      );
      expect(bloomed.getPixel(2, 2).r, 255);
      expect(bloomed.getPixel(2, 2).a, 180);
      expect(bloomed.getPixel(2, 1).r, greaterThan(0));
      expect(bloomed.getPixel(2, 1).a, 200);
      expect(bloomed.getPixel(0, 0).r, 0);
      expect(source.getPixel(2, 1).r, 0);
      expect(source.getPixel(2, 2).a, 180);

      final softer = ImageBloom.apply(
        source,
        threshold: 0.5,
        radius: 1,
        intensity: 0.5,
      );
      expect(softer.getPixel(2, 1).r, lessThan(bloomed.getPixel(2, 1).r));

      final noRadius = ImageBloom.apply(
        source,
        threshold: 0.5,
        radius: 0,
        intensity: 1,
      );
      expect(noRadius.getPixel(2, 2).r, 255);
      expect(noRadius.getPixel(2, 1).r, 0);

      final dark = img.Image(width: 3, height: 3, numChannels: 4);
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 3; x++) {
          dark.setPixelRgba(x, y, 50, 50, 50, 255);
        }
      }
      final below = ImageBloom.apply(
        dark,
        threshold: 0.6,
        radius: 1,
        intensity: 1,
      );
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 3; x++) {
          expect(below.getPixel(x, y).r, 50);
        }
      }
      final above = ImageBloom.apply(
        dark,
        threshold: 0.1,
        radius: 1,
        intensity: 1,
      );
      expect(above.getPixel(1, 1).r, greaterThan(50));

      expect(
        () => ImageBloom.apply(dark, threshold: -0.1),
        throwsArgumentError,
      );
      expect(() => ImageBloom.apply(dark, threshold: 1.1), throwsArgumentError);
      expect(
        () => ImageBloom.apply(dark, threshold: double.nan),
        throwsArgumentError,
      );
      expect(() => ImageBloom.apply(dark, radius: -1), throwsArgumentError);
      expect(() => ImageBloom.apply(dark, radius: 51), throwsArgumentError);
      expect(
        () => ImageBloom.apply(dark, intensity: -0.1),
        throwsArgumentError,
      );
      expect(() => ImageBloom.apply(dark, intensity: 2.1), throwsArgumentError);
      expect(
        () => ImageBloom.apply(dark, intensity: double.nan),
        throwsArgumentError,
      );

      final pngBytes = Uint8List.fromList(img.encodePng(dark));
      final png = ImageBloom.applyBytes(pngBytes, threshold: 0.1, radius: 1);
      expect(img.decodePng(png)!.width, 3);
      final jpg = ImageBloom.applyBytes(
        pngBytes,
        threshold: 0.1,
        radius: 1,
        outputFormat: 'jpg',
        jpegQuality: 80,
      );
      expect(img.decodeJpg(jpg)!.width, 3);
      expect(
        () => ImageBloom.applyBytes(pngBytes, outputFormat: 'webp'),
        throwsArgumentError,
      );
      expect(
        () => ImageBloom.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageBloom.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageBloom.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(() => ImageBloom.applyBytes(Uint8List(0)), throwsFormatException);
    });
  });

  group('Query String ↔ JSON', () {
    test('parses query strings and builds encoded query strings from JSON', () {
      expect(parseQueryString(''), isEmpty);
      expect(parseQueryString('?'), isEmpty);
      expect(parseQueryString('&&'), isEmpty);
      expect(parseQueryString('a=1&b=two'), {'a': '1', 'b': 'two'});
      expect(parseQueryString('?a=1&b=2'), {'a': '1', 'b': '2'});
      expect(
        parseQueryString('https://example.com/path?x=hello+world&y=%2F#frag'),
        {'x': 'hello world', 'y': '/'},
      );
      expect(parseQueryString('a=1#frag'), {'a': '1'});
      expect(parseQueryString('flag&other='), {'flag': '', 'other': ''});
      expect(parseQueryString('a%20b=c%2Bd'), {'a b': 'c+d'});
      expect(parseQueryString('tag=red&tag=blue&tag=green'), {
        'tag': ['red', 'blue', 'green'],
      });
      expect(parseQueryString('tag[]=red&tag[]=blue'), {
        'tag': ['red', 'blue'],
      });
      expect(parseQueryString('tag=red&tag[]=blue'), {
        'tag': ['red', 'blue'],
      });
      expect(parseQueryString('tag[]=red'), {
        'tag': ['red'],
      });

      expect(
        queryStringFromMap({
          'a': '1',
          'b': 'hello world',
          'tags': ['red', 'blue'],
          'flag': null,
          'plus': 'a+b',
        }),
        'a=1&b=hello+world&tags=red&tags=blue&flag=&plus=a%2Bb',
      );
      expect(
        queryStringFromMap({
          'n': 1,
          'f': true,
          'list': [1, false, null],
          'empty': <String>[],
        }),
        'n=1&f=true&list=1&list=false&list=',
      );
      expect(queryStringFromMap({}), '');
      expect(
        buildQueryString('{"a":"x y","list":[1,2]}'),
        'a=x+y&list=1&list=2',
      );
      expect(formatQueryJson('a=1&b=two'), '{\n  "a": "1",\n  "b": "two"\n}');
      final roundTrip = queryStringFromMap({
        'q': 'a b',
        'tags': ['x', 'y'],
      });
      expect(parseQueryString(roundTrip), {
        'q': 'a b',
        'tags': ['x', 'y'],
      });

      expect(() => parseQueryString('=x'), throwsFormatException);
      expect(() => parseQueryString('[]=x'), throwsFormatException);
      expect(() => parseQueryString('bad=%ZZ'), throwsFormatException);
      expect(() => buildQueryString('{"a":'), throwsFormatException);
      expect(() => buildQueryString('[1,2]'), throwsFormatException);
      expect(() => buildQueryString('"text"'), throwsFormatException);
      expect(() => buildQueryString('{"a":{"b":1}}'), throwsFormatException);
      expect(() => buildQueryString('{"a":[{"b":1}]}'), throwsFormatException);
      expect(() => queryStringFromMap({'': 'x'}), throwsFormatException);
    });
  });

  group('Frequency Converter', () {
    test('converts frequency units and formats equivalent period', () {
      expect(
        convertFrequency(value: 1, fromUnitId: 'khz', toUnitId: 'hz'),
        closeTo(1000, 1e-9),
      );
      expect(
        convertFrequency(value: 1, fromUnitId: 'khz', toUnitId: 'mhz'),
        closeTo(0.001, 1e-12),
      );
      expect(
        convertFrequency(value: 1, fromUnitId: 'khz', toUnitId: 'ghz'),
        closeTo(0.000001, 1e-15),
      );
      expect(
        convertFrequency(value: 1, fromUnitId: 'khz', toUnitId: 'rpm'),
        closeTo(60000, 1e-9),
      );
      expect(
        convertFrequency(value: 60, fromUnitId: 'rpm', toUnitId: 'hz'),
        closeTo(1, 1e-12),
      );
      expect(
        convertFrequency(value: 1e9, fromUnitId: 'hz', toUnitId: 'ghz'),
        closeTo(1, 1e-12),
      );
      expect(
        convertFrequency(value: 500, fromUnitId: 'hz', toUnitId: 'khz'),
        closeTo(0.5, 1e-12),
      );
      expect(convertFrequency(value: 0, fromUnitId: 'hz', toUnitId: 'rpm'), 0);

      expect(formatFrequency(1000), '1000');
      expect(formatFrequency(1.5), '1.5');
      expect(formatFrequency(0.001), '0.001');
      expect(formatFrequency(-0.0000000000001), '0');
      expect(formatFrequency(double.nan), '');
      expect(formatFrequency(double.infinity), '');

      expect(formatFrequencyPeriod(500), '2 ms');
      expect(formatFrequencyPeriod(2), '500 ms');
      expect(formatFrequencyPeriod(0.2), '5 s');
      expect(formatFrequencyPeriod(1000), '1 ms');
      expect(formatFrequencyPeriod(1000000), '1 µs');
      expect(formatFrequencyPeriod(1000000000), '1 ns');
      expect(formatFrequencyPeriod(0), '—');
      expect(formatFrequencyPeriod(-5), '—');
      expect(formatFrequencyPeriod(double.nan), '—');
      expect(frequencyUnits, hasLength(5));

      expect(
        () => convertFrequency(value: -1, fromUnitId: 'hz', toUnitId: 'khz'),
        throwsArgumentError,
      );
      expect(
        () => convertFrequency(
          value: double.nan,
          fromUnitId: 'hz',
          toUnitId: 'khz',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertFrequency(
          value: double.infinity,
          fromUnitId: 'hz',
          toUnitId: 'khz',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertFrequency(value: 1, fromUnitId: 'bogus', toUnitId: 'hz'),
        throwsArgumentError,
      );
      expect(
        () => convertFrequency(value: 1, fromUnitId: 'hz', toUnitId: 'bogus'),
        throwsArgumentError,
      );
    });
  });

  group('Polybius Square Cipher', () {
    test('encodes and decodes Polybius coordinate pairs', () {
      expect(polybiusSquare, hasLength(5));
      expect(polybiusSquare.every((row) => row.length == 5), isTrue);
      expect(encodePolybius('HELLO'), '23 15 31 31 34');
      expect(decodePolybius('23 15 31 31 34'), 'HELLO');
      expect(decodePolybius('23-15,31/31|34'), 'HELLO');
      expect(decodePolybius('2315313134'), 'HELLO');
      expect(encodePolybius('hello'), '23 15 31 31 34');
      expect(encodePolybius('Hi, 123!'), '23 24');
      expect(encodePolybius('JIVE'), '24 24 51 15');
      expect(decodePolybius('24 24 51 15'), 'IIVE');
      expect(encodePolybius('HELLO', separator: ''), '2315313134');
      expect(encodePolybius('HELLO', separator: '-'), '23-15-31-31-34');
      expect(decodePolybius('11 55'), 'AZ');
      expect(encodePolybius(''), '');
      expect(decodePolybius(''), '');

      expect(() => decodePolybius('2'), throwsFormatException);
      expect(() => decodePolybius('23 1'), throwsFormatException);
      expect(() => decodePolybius('61'), throwsFormatException);
      expect(() => decodePolybius('10'), throwsFormatException);
      expect(() => decodePolybius('ab'), throwsFormatException);
      expect(() => decodePolybius('2x'), throwsFormatException);
    });
  });

  group('Image Chromatic Aberration', () {
    test('offsets red and blue channels horizontally and vertically', () {
      final source = img.Image(width: 5, height: 1, numChannels: 4);
      final pixels = [
        [10, 20, 30],
        [40, 50, 60],
        [70, 80, 90],
        [100, 110, 120],
        [130, 140, 150],
      ];
      for (var x = 0; x < 5; x++) {
        source.setPixelRgba(
          x,
          0,
          pixels[x][0],
          pixels[x][1],
          pixels[x][2],
          200,
        );
      }
      final horizontal = ImageChromaticAberration.apply(source, offset: 1);
      expect(horizontal.getPixel(0, 0).r, 10);
      expect(horizontal.getPixel(0, 0).g, 20);
      expect(horizontal.getPixel(0, 0).b, 60);
      expect(horizontal.getPixel(0, 0).a, 200);
      expect(horizontal.getPixel(2, 0).r, 40);
      expect(horizontal.getPixel(2, 0).g, 80);
      expect(horizontal.getPixel(2, 0).b, 120);
      expect(horizontal.getPixel(4, 0).r, 100);
      expect(horizontal.getPixel(4, 0).g, 140);
      expect(horizontal.getPixel(4, 0).b, 150);
      expect(source.getPixel(2, 0).r, 70);

      final verticalSource = img.Image(width: 1, height: 3, numChannels: 4);
      verticalSource.setPixelRgba(0, 0, 10, 20, 30, 255);
      verticalSource.setPixelRgba(0, 1, 40, 50, 60, 255);
      verticalSource.setPixelRgba(0, 2, 70, 80, 90, 255);
      final vertical = ImageChromaticAberration.apply(
        verticalSource,
        offset: 1,
        vertical: true,
      );
      expect(vertical.getPixel(0, 0).r, 10);
      expect(vertical.getPixel(0, 0).g, 20);
      expect(vertical.getPixel(0, 0).b, 60);
      expect(vertical.getPixel(0, 1).r, 10);
      expect(vertical.getPixel(0, 1).g, 50);
      expect(vertical.getPixel(0, 1).b, 90);
      expect(vertical.getPixel(0, 2).r, 40);
      expect(vertical.getPixel(0, 2).g, 80);
      expect(vertical.getPixel(0, 2).b, 90);

      final unchanged = ImageChromaticAberration.apply(source, offset: 0);
      expect(unchanged.getPixel(2, 0).r, 70);
      expect(unchanged.getPixel(2, 0).g, 80);
      expect(unchanged.getPixel(2, 0).b, 90);

      final uniform = img.Image(width: 3, height: 3, numChannels: 4);
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 3; x++) {
          uniform.setPixelRgba(x, y, 12, 34, 56, 255);
        }
      }
      final uniformResult = ImageChromaticAberration.apply(uniform);
      expect(uniformResult.getPixel(1, 1).r, 12);
      expect(uniformResult.getPixel(1, 1).g, 34);
      expect(uniformResult.getPixel(1, 1).b, 56);

      expect(
        () => ImageChromaticAberration.apply(source, offset: -1),
        throwsArgumentError,
      );
      expect(
        () => ImageChromaticAberration.apply(source, offset: 51),
        throwsArgumentError,
      );

      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final png = ImageChromaticAberration.applyBytes(pngBytes, offset: 1);
      expect(img.decodePng(png)!.width, 5);
      final jpg = ImageChromaticAberration.applyBytes(
        pngBytes,
        offset: 1,
        outputFormat: 'jpg',
        jpegQuality: 80,
      );
      expect(img.decodeJpg(jpg)!.width, 5);
      expect(
        () =>
            ImageChromaticAberration.applyBytes(pngBytes, outputFormat: 'webp'),
        throwsArgumentError,
      );
      expect(
        () => ImageChromaticAberration.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageChromaticAberration.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
      expect(
        () =>
            ImageChromaticAberration.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageChromaticAberration.applyBytes(Uint8List(0)),
        throwsFormatException,
      );
    });
  });

  group('Shell Quote Converter', () {
    test('quotes POSIX arguments and splits shell-like words', () {
      expect(shellQuote('hello'), 'hello');
      expect(shellQuote(''), "''");
      expect(shellQuote('hello world'), "'hello world'");
      expect(shellQuote("it's"), r"'it'\''s'");
      expect(shellQuote(r'a$b'), r"'a$b'");
      expect(shellQuote('line1\nline2'), "'line1\nline2'");
      expect(shellQuote('a*b'), "'a*b'");
      expect(shellQuote('-n'), '-n');
      expect(
        shellQuote('foo_bar@1.2:3/4=5,6+7%-8'),
        'foo_bar@1.2:3/4=5,6+7%-8',
      );
      expect(shellQuote('a~b'), "'a~b'");

      expect(shellJoin([]), '');
      expect(
        shellJoin(['echo', 'hello world', "it's"]),
        r"echo 'hello world' 'it'\''s'",
      );

      expect(shellSplit(''), isEmpty);
      expect(shellSplit('   \t\n '), isEmpty);
      expect(shellSplit('echo "hello world" \'single quoted\''), [
        'echo',
        'hello world',
        'single quoted',
      ]);
      expect(shellSplit('a b\tc\nd\r'), ['a', 'b', 'c', 'd']);
      expect(shellSplit('ab"cd"ef'), ['abcdef']);
      expect(shellSplit("''"), ['']);
      expect(shellSplit('""'), ['']);
      expect(shellSplit(r'a\ b'), ['a b']);
      expect(shellSplit(r'a\ b c'), ['a b', 'c']);
      expect(shellSplit('one\\\ntwo'), ['onetwo']);
      expect(shellSplit(r'"a\"b\\c\$d"'), ['a"b\\c\$d']);
      expect(shellSplit(r'"a\qb"'), [r'a\qb']);
      expect(shellSplit(r'foo\ bar "baz qux"'), ['foo bar', 'baz qux']);

      expect(formatShellSplit('a "b c"'), '[\n  "a",\n  "b c"\n]');

      expect(() => shellSplit("'unterminated"), throwsFormatException);
      expect(() => shellSplit('"unterminated'), throwsFormatException);
      expect(() => shellSplit('trailing\\'), throwsFormatException);
      expect(() => shellSplit('"trailing\\'), throwsFormatException);
    });
  });

  group('Braille Converter', () {
    test('encodes and decodes Grade 1 Unicode Braille', () {
      String cells(List<int> bits) =>
          String.fromCharCodes([for (final bit in bits) 0x2800 + bit]);

      expect(encodeBraille('abc'), cells([1, 3, 9]));
      expect(encodeBraille('w'), cells([58]));
      expect(encodeBraille(''), '');
      expect(decodeBraille(''), '');
      expect(encodeBraille(' '), cells([0]));
      expect(encodeBraille('\n'), '\n');
      expect(encodeBraille(','), cells([2]));
      expect(encodeBraille('.'), cells([50]));
      expect(encodeBraille('?'), cells([38]));
      expect(encodeBraille('!'), cells([22]));
      expect(encodeBraille("'"), cells([4]));
      expect(encodeBraille('-'), cells([36]));

      expect(encodeBraille('A'), cells([32, 1]));
      expect(encodeBraille('123'), cells([60, 1, 3, 9]));
      expect(encodeBraille('0'), cells([60, 26]));
      expect(encodeBraille('A1b'), cells([32, 1, 60, 1, 48, 3]));
      expect(encodeBraille('a#b'), cells([1, 3]));
      expect(encodeBraille('AéB'), cells([32, 1, 32, 3]));

      const sample = 'Hello, world! 0123456789\nNext?';
      expect(decodeBraille(encodeBraille(sample)), sample);
      expect(decodeBraille(encodeBraille('A1b 12a 9Z')), 'A1b 12a 9Z');
      expect(
        decodeBraille(
          encodeBraille('The quick brown fox jumps over the lazy dog.'),
        ),
        'The quick brown fox jumps over the lazy dog.',
      );
      expect(decodeBraille('${cells([1])} ${cells([3])}'), 'a b');

      final alphabet = encodeBraille(
        'abcdefghijklmnopqrstuvwxyz ABCDEFGHIJKLMNOPQRSTUVWXYZ 0123456789',
      );
      expect(
        decodeBraille(alphabet),
        'abcdefghijklmnopqrstuvwxyz ABCDEFGHIJKLMNOPQRSTUVWXYZ 0123456789',
      );

      expect(() => decodeBraille('hello'), throwsFormatException);
      expect(
        () => decodeBraille(String.fromCharCode(0x2800 + 63)),
        throwsFormatException,
      );
    });
  });

  group('Image Oil Paint', () {
    test('applies Kuwahara filtering with radius and alpha preservation', () {
      final source = img.Image(width: 5, height: 5, numChannels: 4);
      for (var y = 0; y < 5; y++) {
        for (var x = 0; x < 5; x++) {
          source.setPixelRgba(x, y, 0, 0, 0, 200);
        }
      }
      source.setPixelRgba(2, 2, 255, 255, 255, 180);

      final filtered = ImageOilPaint.apply(source, radius: 1);
      expect(filtered.getPixel(2, 2).r, 64);
      expect(filtered.getPixel(2, 2).g, 64);
      expect(filtered.getPixel(2, 2).b, 64);
      expect(filtered.getPixel(2, 2).a, 180);
      expect(filtered.getPixel(2, 1).r, 0);
      expect(filtered.getPixel(2, 1).a, 200);
      expect(source.getPixel(2, 2).r, 255);
      expect(source.getPixel(2, 2).a, 180);

      final radiusZero = ImageOilPaint.apply(source, radius: 0);
      expect(radiusZero.getPixel(2, 2).r, 255);
      expect(radiusZero.getPixel(2, 1).r, 0);
      expect(radiusZero.getPixel(2, 2).a, 180);
      expect(ImageOilPaint.apply(source, radius: 1), isNot(null));

      final uniform = img.Image(width: 3, height: 3, numChannels: 4);
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 3; x++) {
          uniform.setPixelRgba(x, y, 12, 34, 56, 255);
        }
      }
      final uniformResult = ImageOilPaint.apply(uniform, radius: 2);
      expect(uniformResult.getPixel(1, 1).r, 12);
      expect(uniformResult.getPixel(1, 1).g, 34);
      expect(uniformResult.getPixel(1, 1).b, 56);
      expect(uniformResult.getPixel(1, 1).a, 255);

      expect(
        () => ImageOilPaint.apply(source, radius: -1),
        throwsArgumentError,
      );
      expect(() => ImageOilPaint.apply(source, radius: 6), throwsArgumentError);

      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final png = ImageOilPaint.applyBytes(pngBytes, radius: 1);
      expect(img.decodePng(png)!.width, 5);
      final jpg = ImageOilPaint.applyBytes(
        pngBytes,
        radius: 1,
        outputFormat: 'jpg',
        jpegQuality: 80,
      );
      expect(img.decodeJpg(jpg)!.width, 5);
      expect(
        () => ImageOilPaint.applyBytes(pngBytes, outputFormat: 'webp'),
        throwsArgumentError,
      );
      expect(
        () => ImageOilPaint.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageOilPaint.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageOilPaint.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageOilPaint.applyBytes(Uint8List(0)),
        throwsFormatException,
      );
    });
  });

  group('HTML Meta Tag Generator', () {
    test('generates escaped SEO, Open Graph, and Twitter tags', () {
      expect(
        escapeMetaHtml('a & b < c > d "e" \'f\''),
        'a &amp; b &lt; c &gt; d &quot;e&quot; &#39;f&#39;',
      );
      expect(
        generateMetaTags(),
        '<meta charset="utf-8">\n'
        '<meta name="viewport" content="width=device-width, initial-scale=1">\n'
        '<meta name="robots" content="index, follow">\n'
        '<meta property="og:type" content="website">\n'
        '<meta name="twitter:card" content="summary_large_image">',
      );
      expect(
        generateMetaTags(
          title: 'Only',
          robots: '',
          twitterCard: '',
          pageType: '',
        ),
        '<meta charset="utf-8">\n'
        '<meta name="viewport" content="width=device-width, initial-scale=1">\n'
        '<title>Only</title>\n'
        '<meta property="og:title" content="Only">',
      );
      expect(generateMetaTags(title: '   '), isNot(contains('<title>')));

      final tags = generateMetaTags(
        title: '  Hello & "World"  ',
        description: 'A <b>test</b>',
        url: 'https://example.com/?a=1&b=2',
        imageUrl: 'https://example.com/img.png',
        siteName: "O'Reilly",
        author: 'Ada',
        robots: 'noindex, nofollow',
        twitterCard: 'summary',
        themeColor: '#fff',
        pageType: 'article',
      );
      expect(tags, contains('<title>Hello &amp; &quot;World&quot;</title>'));
      expect(
        tags,
        contains(
          '<meta name="description" content="A &lt;b&gt;test&lt;/b&gt;">',
        ),
      );
      expect(tags, contains('<meta name="author" content="Ada">'));
      expect(
        tags,
        contains('<meta name="robots" content="noindex, nofollow">'),
      );
      expect(
        tags,
        contains(
          '<link rel="canonical" href="https://example.com/?a=1&amp;b=2">',
        ),
      );
      expect(tags, contains('<meta name="theme-color" content="#fff">'));
      expect(
        tags,
        contains(
          '<meta property="og:title" content="Hello &amp; &quot;World&quot;">',
        ),
      );
      expect(
        tags,
        contains(
          '<meta property="og:description" content="A &lt;b&gt;test&lt;/b&gt;">',
        ),
      );
      expect(
        tags,
        contains(
          '<meta property="og:url" content="https://example.com/?a=1&amp;b=2">',
        ),
      );
      expect(
        tags,
        contains(
          '<meta property="og:image" content="https://example.com/img.png">',
        ),
      );
      expect(
        tags,
        contains('<meta property="og:site_name" content="O&#39;Reilly">'),
      );
      expect(tags, contains('<meta property="og:type" content="article">'));
      expect(tags, contains('<meta name="twitter:card" content="summary">'));
      expect(
        tags,
        contains(
          '<meta name="twitter:title" content="Hello &amp; &quot;World&quot;">',
        ),
      );
      expect(
        tags,
        contains(
          '<meta name="twitter:description" content="A &lt;b&gt;test&lt;/b&gt;">',
        ),
      );
      expect(
        tags,
        contains(
          '<meta name="twitter:image" content="https://example.com/img.png">',
        ),
      );
      expect(tags.split('\n').length, 18);
    });
  });

  group('CSV Merger', () {
    test('merges CSV tables with unioned or positional headers', () {
      expect(
        mergeCsvTables(['name,age\nAlice,30\n', 'name,city\nBob,Paris\n']),
        'name,age,city\nAlice,30,\nBob,,Paris',
      );
      expect(mergeCsvTables(['a,b\n1,2', 'b,a\n4,3']), 'a,b\n1,2\n3,4');
      expect(mergeCsvTables(['a,b\n1,2\n3,4,5', 'a\n6']), 'a,b\n1,2\n3,4\n6,');
      expect(mergeCsvTables(['', 'a,b\n1,2']), 'a,b\n1,2');
      expect(mergeCsvTables(['', '   ']), '');
      expect(
        mergeCsvTables(['1,2\n3,4', '5,6'], hasHeaders: false),
        '1,2\n3,4\n5,6',
      );
      expect(
        mergeCsvTables(['1\n2,3', '4,5,6'], hasHeaders: false),
        '1,,\n2,3,\n4,5,6',
      );
      expect(
        mergeCsvTables(['1,2\n\n\n3,4', ''], hasHeaders: false),
        '1,2\n3,4',
      );
      expect(
        mergeCsvTables(
          ['1,2\n\n\n3,4', ''],
          hasHeaders: false,
          ignoreEmptyRows: false,
        ),
        '1,2\n,\n,\n3,4',
      );
      expect(
        mergeCsvTables([
          ' name , age \n Alice , 30 ',
          'name, age\n Bob , 25 ',
        ], trimValues: true),
        'name,age\nAlice,30\nBob,25',
      );
      expect(mergeCsvTables(['a,b\n1,2\n , ', 'a,b\n3,4']), 'a,b\n1,2\n3,4');
      expect(
        mergeCsvTables(['a;b\n1;2', 'a;b\n3;4'], delimiter: ';'),
        'a;b\n1;2\n3;4',
      );
      final quoted = mergeCsvTables([
        'name,note\nAlice,"hello, world"',
        'name,note\nBob,"a ""quote"""',
      ]);
      final parsed = parseCsvRows(quoted);
      expect(parsed[0], ['name', 'note']);
      expect(parsed[1], ['Alice', 'hello, world']);
      expect(parsed[2], ['Bob', 'a "quote"']);

      expect(
        () => mergeCsvTables(['a,b\n1,2'], delimiter: ''),
        throwsArgumentError,
      );
      expect(
        () => mergeCsvTables(['a,b\n1,2'], delimiter: ',,', hasHeaders: false),
        throwsArgumentError,
      );
      expect(() => mergeCsvTables(['a,b\n"x,1']), throwsFormatException);
    });
  });

  group('Glob Pattern Tester', () {
    test('matches glob patterns with wildcards and character classes', () {
      expect(globMatches('*.dart', 'main.dart'), isTrue);
      expect(globMatches('*.dart', 'lib/main.dart'), isFalse);
      expect(globMatches('*.dart', 'main.dart.bak'), isFalse);
      expect(globMatches('**/*.dart', 'main.dart'), isTrue);
      expect(globMatches('**/*.dart', 'lib/main.dart'), isTrue);
      expect(globMatches('**/*.dart', 'a/b/c.dart'), isTrue);
      expect(globMatches('**/*.dart', 'a/b/c.txt'), isFalse);
      expect(globMatches('lib/**', 'lib/'), isTrue);
      expect(globMatches('lib/**', 'lib/a.dart'), isTrue);
      expect(globMatches('lib/**', 'lib/a/b.dart'), isTrue);
      expect(globMatches('lib/**', 'src/lib.dart'), isFalse);
      expect(globMatches('**', 'a/b/c'), isTrue);
      expect(globMatches('foo/**/bar.txt', 'foo/bar.txt'), isTrue);
      expect(globMatches('foo/**/bar.txt', 'foo/a/bar.txt'), isTrue);
      expect(globMatches('foo/**/bar.txt', 'foo/a/b/bar.txt'), isTrue);
      expect(globMatches('foo/**/bar.txt', 'foo/baz.txt'), isFalse);

      expect(globMatches('file?.txt', 'file1.txt'), isTrue);
      expect(globMatches('file?.txt', 'file10.txt'), isFalse);
      expect(globMatches('file?.txt', 'file/.txt'), isFalse);

      expect(globMatches('[abc]*.txt', 'a.txt'), isTrue);
      expect(globMatches('[abc]*.txt', 'bx.txt'), isTrue);
      expect(globMatches('[abc]*.txt', 'd.txt'), isFalse);
      expect(globMatches('[a-c].md', 'b.md'), isTrue);
      expect(globMatches('[a-c].md', 'd.md'), isFalse);
      expect(globMatches('[!0-9].txt', 'a.txt'), isTrue);
      expect(globMatches('[!0-9].txt', '1.txt'), isFalse);
      expect(globMatches('[^a].txt', 'b.txt'), isTrue);
      expect(globMatches('[!a]', '/'), isFalse);

      expect(globMatches('*.TXT', 'readme.txt'), isFalse);
      expect(globMatches('*.TXT', 'readme.txt', caseSensitive: false), isTrue);
      expect(
        globToRegExp('*.TXT', caseSensitive: false).hasMatch('readme.txt'),
        isTrue,
      );

      expect(globMatches('file(1).txt', 'file(1).txt'), isTrue);
      expect(globMatches('file(1).txt', 'file1.txt'), isFalse);
      expect(globMatches('a+b.md', 'a+b.md'), isTrue);
      expect(globMatches('a.b', 'axb'), isFalse);

      expect(
        filterGlobPaths('**/*.dart', [
          'README.md',
          'lib/main.dart',
          'test/app_test.dart',
          'lib/main.txt',
        ]),
        ['lib/main.dart', 'test/app_test.dart'],
      );
      expect(filterGlobPaths('*.md', ['README.md', 'lib/a.md']), ['README.md']);

      expect(() => globToRegExp('[abc'), throwsFormatException);
      expect(() => globToRegExp('[]'), throwsFormatException);
      expect(() => globToRegExp('[!]'), throwsFormatException);
    });
  });

  group('Image Swirl', () {
    test('swirls pixels around center with radial falloff', () {
      final source = img.Image(width: 5, height: 5, numChannels: 4);
      for (var y = 0; y < 5; y++) {
        for (var x = 0; x < 5; x++) {
          source.setPixelRgba(x, y, x * 40, y * 40, 100, 200);
        }
      }
      final swirled = ImageSwirl.apply(source, angleDegrees: 180, radius: 1.0);
      expect(swirled.getPixel(2, 2).r, 80);
      expect(swirled.getPixel(2, 2).g, 80);
      expect(swirled.getPixel(2, 2).b, 100);
      expect(swirled.getPixel(2, 2).a, 200);
      expect(swirled.getPixel(3, 2).g, isNot(80));
      expect(swirled.getPixel(0, 0).r, 0);
      expect(swirled.getPixel(0, 0).g, 0);
      expect(swirled.getPixel(0, 0).b, 100);
      expect(swirled.getPixel(0, 0).a, 200);
      expect(source.getPixel(3, 2).g, 80);

      final smallRadius = ImageSwirl.apply(
        source,
        angleDegrees: 90,
        radius: 0.3,
      );
      expect(smallRadius.getPixel(0, 0).r, 0);
      expect(smallRadius.getPixel(4, 4).r, 160);

      final zeroAngle = ImageSwirl.apply(source, angleDegrees: 0);
      expect(zeroAngle.getPixel(3, 2).g, 80);
      final zeroRadius = ImageSwirl.apply(source, radius: 0);
      expect(zeroRadius.getPixel(3, 2).g, 80);

      final uniform = img.Image(width: 3, height: 3, numChannels: 4);
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 3; x++) {
          uniform.setPixelRgba(x, y, 12, 34, 56, 180);
        }
      }
      final uniformResult = ImageSwirl.apply(uniform);
      expect(uniformResult.getPixel(1, 1).r, 12);
      expect(uniformResult.getPixel(1, 1).g, 34);
      expect(uniformResult.getPixel(1, 1).b, 56);
      expect(uniformResult.getPixel(1, 1).a, 180);

      expect(
        () => ImageSwirl.apply(source, angleDegrees: -721),
        throwsArgumentError,
      );
      expect(
        () => ImageSwirl.apply(source, angleDegrees: 721),
        throwsArgumentError,
      );
      expect(
        () => ImageSwirl.apply(source, angleDegrees: double.nan),
        throwsArgumentError,
      );
      expect(() => ImageSwirl.apply(source, radius: -0.1), throwsArgumentError);
      expect(() => ImageSwirl.apply(source, radius: 1.6), throwsArgumentError);
      expect(
        () => ImageSwirl.apply(source, radius: double.nan),
        throwsArgumentError,
      );

      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final png = ImageSwirl.applyBytes(pngBytes, angleDegrees: 90);
      expect(img.decodePng(png)!.width, 5);
      final jpg = ImageSwirl.applyBytes(
        pngBytes,
        angleDegrees: 90,
        outputFormat: 'jpg',
        jpegQuality: 80,
      );
      expect(img.decodeJpg(jpg)!.width, 5);
      expect(
        () => ImageSwirl.applyBytes(pngBytes, outputFormat: 'webp'),
        throwsArgumentError,
      );
      expect(
        () => ImageSwirl.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageSwirl.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageSwirl.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(() => ImageSwirl.applyBytes(Uint8List(0)), throwsFormatException);
    });
  });

  group('Power Converter', () {
    test('converts between power units and formats values', () {
      expect(
        convertPower(value: 1, fromUnitId: 'kw', toUnitId: 'w'),
        closeTo(1000, 1e-9),
      );
      expect(
        convertPower(value: 1, fromUnitId: 'kw', toUnitId: 'hp'),
        closeTo(1.34102209, 1e-6),
      );
      expect(
        convertPower(value: 1, fromUnitId: 'hp', toUnitId: 'w'),
        closeTo(745.699871582, 1e-6),
      );
      expect(
        convertPower(value: 1, fromUnitId: 'hp', toUnitId: 'ps'),
        closeTo(1.013869665, 1e-6),
      );
      expect(
        convertPower(value: 1, fromUnitId: 'ps', toUnitId: 'hp'),
        closeTo(0.986320071, 1e-6),
      );
      expect(
        convertPower(value: 1, fromUnitId: 'btu-h', toUnitId: 'w'),
        closeTo(0.293071070, 1e-6),
      );
      expect(
        convertPower(value: 1, fromUnitId: 'ft-lb-s', toUnitId: 'w'),
        closeTo(1.355817948, 1e-6),
      );
      expect(
        convertPower(value: 1, fromUnitId: 'hp', toUnitId: 'btu-h'),
        closeTo(2544.433577644, 1e-4),
      );
      expect(
        convertPower(value: 1, fromUnitId: 'mw', toUnitId: 'kw'),
        closeTo(1000, 1e-9),
      );
      expect(convertPower(value: 0, fromUnitId: 'w', toUnitId: 'hp'), 0);

      expect(formatPower(1000), '1000');
      expect(formatPower(745.699871582), '745.6999');
      expect(formatPower(0.001), '0.001');
      expect(formatPower(-0.0000000000001), '0');
      expect(formatPower(double.nan), '');
      expect(formatPower(double.infinity), '');
      expect(powerUnits, hasLength(8));

      expect(
        () => convertPower(value: -1, fromUnitId: 'w', toUnitId: 'kw'),
        throwsArgumentError,
      );
      expect(
        () => convertPower(value: double.nan, fromUnitId: 'w', toUnitId: 'kw'),
        throwsArgumentError,
      );
      expect(
        () => convertPower(
          value: double.infinity,
          fromUnitId: 'w',
          toUnitId: 'kw',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertPower(value: 1, fromUnitId: 'bogus', toUnitId: 'w'),
        throwsArgumentError,
      );
      expect(
        () => convertPower(value: 1, fromUnitId: 'w', toUnitId: 'bogus'),
        throwsArgumentError,
      );
    });
  });

  group('Secure Random Bytes Generator', () {
    test('generates deterministic injected bytes and formats output', () {
      final first = generateSecureRandomBytes(16, random: math.Random(1));
      final second = generateSecureRandomBytes(16, random: math.Random(1));
      final other = generateSecureRandomBytes(16, random: math.Random(2));
      expect(first, hasLength(16));
      expect(first, second);
      expect(first, isNot(other));
      expect(first.every((byte) => byte >= 0 && byte <= 255), isTrue);
      expect(
        generateSecureRandomBytes(1, random: math.Random(1)),
        hasLength(1),
      );
      expect(
        generateSecureRandomBytes(4096, random: math.Random(1)),
        hasLength(4096),
      );
      expect(generateSecureRandomBytes(4), hasLength(4));

      final bytes = Uint8List.fromList([0, 15, 255, 128]);
      expect(formatRandomBytes(bytes), '000fff80');
      expect(formatRandomBytes(bytes, format: 'HEX'), '000fff80');
      final standard = formatRandomBytes(bytes, format: 'base64');
      expect(base64Decode(standard), bytes);
      final urlSafe = formatRandomBytes(bytes, format: 'base64url');
      expect(base64Url.decode(urlSafe), bytes);
      final special = Uint8List.fromList([251, 255, 190]);
      final specialUrl = formatRandomBytes(special, format: 'base64url');
      expect(specialUrl.contains('+'), isFalse);
      expect(specialUrl.contains('/'), isFalse);
      expect(base64Url.decode(specialUrl), special);

      expect(formatRandomBytes(Uint8List(0)), '');
      expect(formatRandomBytes(Uint8List(0), format: 'base64'), '');
      expect(formatRandomBytes(Uint8List(0), format: 'base64url'), '');

      expect(() => generateSecureRandomBytes(0), throwsArgumentError);
      expect(() => generateSecureRandomBytes(-1), throwsArgumentError);
      expect(() => generateSecureRandomBytes(4097), throwsArgumentError);
      expect(
        () => formatRandomBytes(bytes, format: 'raw'),
        throwsArgumentError,
      );
    });
  });

  group('JSON Pointer Evaluator', () {
    test('resolves RFC 6901 JSON Pointer paths and escapes', () {
      final document = <String, dynamic>{
        'foo': ['bar', 'baz'],
        '': 0,
        'a/b': 1,
        'c%d': 2,
        'e^f': 3,
        'g|h': 4,
        'i\\j': 5,
        'k"l': 6,
        ' ': 7,
        'm~n': 8,
        'm~1n': 'tilt-one',
        'nullValue': null,
        'falseValue': false,
        'zero': 0,
      };
      expect(resolveJsonPointer(document, ''), same(document));
      expect(resolveJsonPointer(document, '/foo'), ['bar', 'baz']);
      expect(resolveJsonPointer(document, '/foo/0'), 'bar');
      expect(resolveJsonPointer(document, '/foo/1'), 'baz');
      expect(resolveJsonPointer(document, '/'), 0);
      expect(resolveJsonPointer(document, '/a~1b'), 1);
      expect(resolveJsonPointer(document, '/c%d'), 2);
      expect(resolveJsonPointer(document, '/e^f'), 3);
      expect(resolveJsonPointer(document, '/g|h'), 4);
      expect(resolveJsonPointer(document, '/i\\j'), 5);
      expect(resolveJsonPointer(document, '/k"l'), 6);
      expect(resolveJsonPointer(document, '/ '), 7);
      expect(resolveJsonPointer(document, '/m~0n'), 8);
      expect(resolveJsonPointer(document, '/m~01n'), 'tilt-one');
      expect(resolveJsonPointer(document, '/nullValue'), isNull);
      expect(resolveJsonPointer(document, '/falseValue'), false);
      expect(resolveJsonPointer(document, '/zero'), 0);

      final nested = <String, dynamic>{
        '': {'': 'nested'},
      };
      expect(resolveJsonPointer(nested, '//'), 'nested');

      expect(formatJsonPointerResult(document, '/foo/0'), '"bar"');
      expect(
        formatJsonPointerResult(document, '/foo'),
        '[\n  "bar",\n  "baz"\n]',
      );
      expect(formatJsonPointerResult(document, '/nullValue'), 'null');

      expect(() => resolveJsonPointer(document, 'foo'), throwsFormatException);
      expect(
        () => resolveJsonPointer(document, '/missing'),
        throwsFormatException,
      );
      expect(
        () => resolveJsonPointer(document, '/foo/2'),
        throwsFormatException,
      );
      expect(
        () => resolveJsonPointer(document, '/foo/-'),
        throwsFormatException,
      );
      expect(
        () => resolveJsonPointer(document, '/foo/01'),
        throwsFormatException,
      );
      expect(
        () => resolveJsonPointer(document, '/foo/x'),
        throwsFormatException,
      );
      expect(
        () => resolveJsonPointer(document, '/foo/0/x'),
        throwsFormatException,
      );
      expect(
        () => resolveJsonPointer(document, '/m~2n'),
        throwsFormatException,
      );
      expect(() => resolveJsonPointer(document, '/m~'), throwsFormatException);
    });
  });

  group('A1Z26 Converter', () {
    test('encodes and decodes letters and alphabet numbers', () {
      expect(encodeA1Z26('ABC'), '1 2 3');
      expect(encodeA1Z26('hello'), '8 5 12 12 15');
      expect(decodeA1Z26('8 5 12 12 15'), 'HELLO');
      expect(decodeA1Z26('8-5,12/12|15'), 'HELLO');
      expect(decodeA1Z26('1 26'), 'AZ');
      expect(decodeA1Z26('01 02'), 'AB');
      expect(encodeA1Z26('Hi, 123!'), '8 9');
      expect(encodeA1Z26('AB', separator: '-'), '1-2');
      expect(decodeA1Z26('1-2-3'), 'ABC');
      expect(encodeA1Z26(''), '');
      expect(decodeA1Z26(''), '');
      expect(decodeA1Z26('   '), '');
      expect(decodeA1Z26('1 2-'), 'AB');
      expect(encodeA1Z26('A#B'), '1 2');

      expect(() => decodeA1Z26('0'), throwsFormatException);
      expect(() => decodeA1Z26('27'), throwsFormatException);
      expect(() => decodeA1Z26('1 0'), throwsFormatException);
      expect(() => decodeA1Z26('abc'), throwsFormatException);
      expect(() => decodeA1Z26('1a 2'), throwsFormatException);
      expect(() => decodeA1Z26('1 100'), throwsFormatException);
    });
  });

  group('Image Color Replacer', () {
    test('replaces target colors within tolerance and preserves alpha', () {
      final source = img.Image(width: 3, height: 1, numChannels: 4);
      source.setPixelRgba(0, 0, 255, 0, 0, 200);
      source.setPixelRgba(1, 0, 250, 5, 5, 255);
      source.setPixelRgba(2, 0, 0, 0, 255, 180);

      final exact = ImageColorReplacer.apply(
        source,
        targetR: 255,
        targetG: 0,
        targetB: 0,
        replacementR: 0,
        replacementG: 255,
        replacementB: 0,
        tolerance: 0,
      );
      final p0 = exact.getPixel(0, 0);
      expect(p0.r, 0);
      expect(p0.g, 255);
      expect(p0.b, 0);
      expect(p0.a, 200);
      final p1 = exact.getPixel(1, 0);
      expect(p1.r, 250);
      expect(p1.g, 5);
      expect(p1.b, 5);
      expect(p1.a, 255);
      final p2 = exact.getPixel(2, 0);
      expect(p2.r, 0);
      expect(p2.b, 255);
      expect(source.getPixel(0, 0).r, 255);

      final near = ImageColorReplacer.apply(
        source,
        targetR: 255,
        targetG: 0,
        targetB: 0,
        replacementR: 10,
        replacementG: 20,
        replacementB: 30,
        tolerance: 0.05,
      );
      expect(near.getPixel(0, 0).r, 10);
      expect(near.getPixel(0, 0).a, 200);
      expect(near.getPixel(1, 0).g, 20);
      expect(near.getPixel(1, 0).a, 255);
      expect(near.getPixel(2, 0).b, 255);
      expect(near.getPixel(2, 0).a, 180);

      final all = ImageColorReplacer.apply(
        source,
        targetR: 255,
        targetG: 0,
        targetB: 0,
        replacementR: 1,
        replacementG: 2,
        replacementB: 3,
        tolerance: 1,
      );
      for (var x = 0; x < 3; x++) {
        expect(all.getPixel(x, 0).r, 1);
        expect(all.getPixel(x, 0).g, 2);
        expect(all.getPixel(x, 0).b, 3);
      }
      expect(all.getPixel(0, 0).a, 200);
      expect(all.getPixel(2, 0).a, 180);

      expect(
        () => ImageColorReplacer.apply(
          source,
          targetR: -1,
          targetG: 0,
          targetB: 0,
          replacementR: 0,
          replacementG: 0,
          replacementB: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorReplacer.apply(
          source,
          targetR: 0,
          targetG: 0,
          targetB: 0,
          replacementR: 0,
          replacementG: 0,
          replacementB: 256,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorReplacer.apply(
          source,
          targetR: 0,
          targetG: 0,
          targetB: 0,
          replacementR: 0,
          replacementG: 0,
          replacementB: 0,
          tolerance: -0.1,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorReplacer.apply(
          source,
          targetR: 0,
          targetG: 0,
          targetB: 0,
          replacementR: 0,
          replacementG: 0,
          replacementB: 0,
          tolerance: 1.1,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorReplacer.apply(
          source,
          targetR: 0,
          targetG: 0,
          targetB: 0,
          replacementR: 0,
          replacementG: 0,
          replacementB: 0,
          tolerance: double.nan,
        ),
        throwsArgumentError,
      );

      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final png = ImageColorReplacer.applyBytes(
        pngBytes,
        targetR: 255,
        targetG: 0,
        targetB: 0,
        replacementR: 0,
        replacementG: 255,
        replacementB: 0,
        tolerance: 0,
      );
      final decodedPng = img.decodePng(png)!;
      expect(decodedPng.getPixel(0, 0).g, 255);
      final jpg = ImageColorReplacer.applyBytes(
        pngBytes,
        targetR: 255,
        targetG: 0,
        targetB: 0,
        replacementR: 0,
        replacementG: 255,
        replacementB: 0,
        tolerance: 0,
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      expect(img.decodeJpg(jpg)!.width, 3);
      expect(
        () => ImageColorReplacer.applyBytes(
          pngBytes,
          targetR: 0,
          targetG: 0,
          targetB: 0,
          replacementR: 0,
          replacementG: 0,
          replacementB: 0,
          outputFormat: 'webp',
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorReplacer.applyBytes(
          pngBytes,
          targetR: 0,
          targetG: 0,
          targetB: 0,
          replacementR: 0,
          replacementG: 0,
          replacementB: 0,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorReplacer.applyBytes(
          pngBytes,
          targetR: 0,
          targetG: 0,
          targetB: 0,
          replacementR: 0,
          replacementG: 0,
          replacementB: 0,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorReplacer.applyBytes(
          Uint8List.fromList([1, 2, 3]),
          targetR: 0,
          targetG: 0,
          targetB: 0,
          replacementR: 0,
          replacementG: 0,
          replacementB: 0,
        ),
        throwsFormatException,
      );
      expect(
        () => ImageColorReplacer.applyBytes(
          Uint8List(0),
          targetR: 0,
          targetG: 0,
          targetB: 0,
          replacementR: 0,
          replacementG: 0,
          replacementB: 0,
        ),
        throwsFormatException,
      );
    });
  });

  group('Torque Converter', () {
    test('converts between metric and imperial torque units', () {
      expect(
        convertTorque(value: 1, fromUnitId: 'knm', toUnitId: 'nm'),
        closeTo(1000, 1e-9),
      );
      expect(
        convertTorque(value: 1, fromUnitId: 'kgfm', toUnitId: 'nm'),
        closeTo(9.80665, 1e-9),
      );
      expect(
        convertTorque(value: 1, fromUnitId: 'lbf-ft', toUnitId: 'nm'),
        closeTo(1.355817948, 1e-9),
      );
      expect(
        convertTorque(value: 1, fromUnitId: 'lbf-in', toUnitId: 'nm'),
        closeTo(0.112984829, 1e-9),
      );
      expect(
        convertTorque(value: 1, fromUnitId: 'dyn-cm', toUnitId: 'nm'),
        closeTo(0.0000001, 1e-15),
      );
      expect(
        convertTorque(value: 1, fromUnitId: 'lbf-ft', toUnitId: 'lbf-in'),
        closeTo(12, 1e-9),
      );
      expect(
        convertTorque(value: 1, fromUnitId: 'kgfm', toUnitId: 'lbf-ft'),
        closeTo(7.233013851, 1e-6),
      );
      expect(convertTorque(value: 0, fromUnitId: 'nm', toUnitId: 'lbf-ft'), 0);

      expect(formatTorque(1000), '1000');
      expect(formatTorque(9.80665), '9.80665');
      expect(formatTorque(0.000001), '0.000001');
      expect(formatTorque(0.0000001), '0');
      expect(formatTorque(-0.0000000000000001), '0');
      expect(formatTorque(double.nan), '');
      expect(formatTorque(double.infinity), '');
      expect(torqueUnits, hasLength(6));

      expect(
        () => convertTorque(value: -1, fromUnitId: 'nm', toUnitId: 'knm'),
        throwsArgumentError,
      );
      expect(
        () =>
            convertTorque(value: double.nan, fromUnitId: 'nm', toUnitId: 'knm'),
        throwsArgumentError,
      );
      expect(
        () => convertTorque(
          value: double.infinity,
          fromUnitId: 'nm',
          toUnitId: 'knm',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertTorque(value: 1, fromUnitId: 'bogus', toUnitId: 'nm'),
        throwsArgumentError,
      );
      expect(
        () => convertTorque(value: 1, fromUnitId: 'nm', toUnitId: 'bogus'),
        throwsArgumentError,
      );
    });
  });

  group('Robots.txt Generator', () {
    test('generates robots.txt with rules, crawl-delay, sitemap, and host', () {
      expect(generateRobotsTxt(), 'User-agent: *\n');
      expect(
        generateRobotsTxt(
          userAgents: [' Googlebot ', 'Bingbot'],
          disallow: ['admin', ' /private/ ', ''],
          allow: ['/public/', 'assets'],
          crawlDelay: '5',
          sitemap: ' https://example.com/sitemap.xml ',
          host: ' example.com ',
        ),
        'User-agent: Googlebot\n'
        'User-agent: Bingbot\n'
        'Disallow: /admin\n'
        'Disallow: /private/\n'
        'Allow: /public/\n'
        'Allow: /assets\n'
        'Crawl-delay: 5\n'
        '\n'
        'Sitemap: https://example.com/sitemap.xml\n'
        'Host: example.com\n',
      );
      expect(
        generateRobotsTxt(
          userAgents: ['*'],
          crawlDelay: '0',
          sitemap: '   ',
          host: '',
        ),
        'User-agent: *\nCrawl-delay: 0\n',
      );
      expect(
        generateRobotsTxt(userAgents: ['ExampleBot'], disallow: ['/']),
        'User-agent: ExampleBot\nDisallow: /\n',
      );

      expect(() => generateRobotsTxt(userAgents: []), throwsArgumentError);
      expect(
        () => generateRobotsTxt(userAgents: ['', '  ']),
        throwsArgumentError,
      );
      expect(() => generateRobotsTxt(crawlDelay: '-1'), throwsArgumentError);
      expect(() => generateRobotsTxt(crawlDelay: 'abc'), throwsArgumentError);
      expect(() => generateRobotsTxt(crawlDelay: 'nan'), throwsArgumentError);
      expect(
        () => generateRobotsTxt(crawlDelay: 'infinity'),
        throwsArgumentError,
      );
    });
  });

  group('Image Channel Mixer', () {
    test('converts images to grayscale with custom channel weights', () {
      final source = img.Image(width: 4, height: 1, numChannels: 4);
      source.setPixelRgba(0, 0, 255, 0, 0, 200);
      source.setPixelRgba(1, 0, 0, 255, 0, 210);
      source.setPixelRgba(2, 0, 0, 0, 255, 220);
      source.setPixelRgba(3, 0, 255, 255, 255, 230);

      final mixed = ImageChannelMixer.apply(source);
      expect(mixed.getPixel(0, 0).r, 76);
      expect(mixed.getPixel(0, 0).g, 76);
      expect(mixed.getPixel(0, 0).b, 76);
      expect(mixed.getPixel(0, 0).a, 200);
      expect(mixed.getPixel(1, 0).r, 150);
      expect(mixed.getPixel(1, 0).a, 210);
      expect(mixed.getPixel(2, 0).r, 29);
      expect(mixed.getPixel(2, 0).a, 220);
      expect(mixed.getPixel(3, 0).r, 255);
      expect(mixed.getPixel(3, 0).a, 230);
      expect(source.getPixel(0, 0).r, 255);

      final single = img.Image(width: 1, height: 1, numChannels: 4);
      single.setPixelRgba(0, 0, 100, 150, 200, 180);
      final redOnly = ImageChannelMixer.apply(
        single,
        redWeight: 1,
        greenWeight: 0,
        blueWeight: 0,
      );
      expect(redOnly.getPixel(0, 0).r, 100);
      expect(redOnly.getPixel(0, 0).a, 180);
      final half = ImageChannelMixer.apply(
        single,
        redWeight: 0.5,
        greenWeight: 0.5,
        blueWeight: 0,
      );
      expect(half.getPixel(0, 0).r, 125);
      final zero = ImageChannelMixer.apply(
        single,
        redWeight: 0,
        greenWeight: 0,
        blueWeight: 0,
      );
      expect(zero.getPixel(0, 0).r, 0);
      final blown = ImageChannelMixer.apply(
        single,
        redWeight: 2,
        greenWeight: 2,
        blueWeight: 2,
      );
      expect(blown.getPixel(0, 0).r, 255);

      expect(
        () => ImageChannelMixer.apply(single, redWeight: -0.1),
        throwsArgumentError,
      );
      expect(
        () => ImageChannelMixer.apply(single, greenWeight: 2.1),
        throwsArgumentError,
      );
      expect(
        () => ImageChannelMixer.apply(single, blueWeight: double.nan),
        throwsArgumentError,
      );

      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final png = ImageChannelMixer.applyBytes(pngBytes);
      expect(img.decodePng(png)!.width, 4);
      final jpg = ImageChannelMixer.applyBytes(
        pngBytes,
        outputFormat: 'jpg',
        jpegQuality: 80,
      );
      expect(img.decodeJpg(jpg)!.width, 4);
      expect(
        () => ImageChannelMixer.applyBytes(pngBytes, outputFormat: 'webp'),
        throwsArgumentError,
      );
      expect(
        () => ImageChannelMixer.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageChannelMixer.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageChannelMixer.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageChannelMixer.applyBytes(Uint8List(0)),
        throwsFormatException,
      );
    });
  });

  group('Timezone Meeting Planner', () {
    test('computes participant local times and business-hour flags', () {
      final names = timezoneZoneNames();
      expect(names, contains('UTC'));
      expect(names.length, greaterThan(20));
      expect(names, orderedEquals([...names]..sort()));
      expect(timezoneOffsetFor('UTC', DateTime.utc(2026, 1, 15)), 0);
      expect(timezoneOffsetFor('Asia/Karachi', DateTime.utc(2026, 1, 15)), 300);
      expect(
        timezoneOffsetFor('America/New_York', DateTime.utc(2026, 1, 15)),
        -300,
      );
      expect(
        timezoneOffsetFor('America/New_York', DateTime.utc(2026, 7, 15)),
        -240,
      );
      expect(timezoneOffsetFor('Europe/London', DateTime.utc(2026, 1, 15)), 0);
      expect(timezoneOffsetFor('Europe/London', DateTime.utc(2026, 7, 15)), 60);
      expect(timezoneOffsetLabel(-300), 'UTC-05:00');
      expect(timezoneOffsetLabel(330), 'UTC+05:30');
      expect(
        () => timezoneOffsetFor('Mars/Base', DateTime.utc(2026, 1, 15)),
        throwsArgumentError,
      );

      final utcFromKolkata = baseWallTimeToUtc(
        DateTime.utc(2026, 1, 15, 9, 0),
        'Asia/Kolkata',
      );
      expect(utcFromKolkata.year, 2026);
      expect(utcFromKolkata.month, 1);
      expect(utcFromKolkata.day, 15);
      expect(utcFromKolkata.hour, 3);
      expect(utcFromKolkata.minute, 30);
      final utcFromNySummer = baseWallTimeToUtc(
        DateTime.utc(2026, 7, 15, 9, 0),
        'America/New_York',
      );
      expect(utcFromNySummer.hour, 13);
      final utcFromUtc = baseWallTimeToUtc(
        DateTime.utc(2026, 1, 15, 14, 0),
        'UTC',
      );
      expect(utcFromUtc.hour, 14);
      expect(
        () => baseWallTimeToUtc(DateTime.utc(2026, 1, 15), 'Mars/Base'),
        throwsArgumentError,
      );

      final times = participantTimes(
        baseWallTime: DateTime.utc(2026, 1, 15, 14, 0),
        baseZone: 'UTC',
        zones: const [
          'UTC',
          'Europe/London',
          'Asia/Kolkata',
          'America/New_York',
          'Asia/Tokyo',
        ],
      );
      expect(times, hasLength(5));
      final byZone = {for (final time in times) time.zone: time};
      expect(byZone['UTC']!.localTime.hour, 14);
      expect(byZone['UTC']!.isBusinessHours, isTrue);
      expect(byZone['Europe/London']!.offsetMinutes, 0);
      expect(byZone['Europe/London']!.isBusinessHours, isTrue);
      expect(byZone['Asia/Kolkata']!.localTime.hour, 19);
      expect(byZone['Asia/Kolkata']!.localTime.minute, 30);
      expect(byZone['Asia/Kolkata']!.offsetMinutes, 330);
      expect(byZone['Asia/Kolkata']!.isBusinessHours, isFalse);
      expect(byZone['America/New_York']!.localTime.hour, 9);
      expect(byZone['America/New_York']!.offsetMinutes, -300);
      expect(byZone['America/New_York']!.offsetLabel, 'UTC-05:00');
      expect(byZone['America/New_York']!.isBusinessHours, isTrue);
      expect(byZone['Asia/Tokyo']!.localTime.hour, 23);
      expect(byZone['Asia/Tokyo']!.isBusinessHours, isFalse);
      expect(businessHoursCount(times), 3);
      expect(
        formatMeetingDateTime(byZone['America/New_York']!.localTime),
        '2026-01-15 09:00',
      );

      final fromKolkata = participantTimes(
        baseWallTime: DateTime.utc(2026, 1, 15, 9, 0),
        baseZone: 'Asia/Kolkata',
        zones: const ['America/New_York', 'Asia/Tokyo', 'Europe/London'],
      );
      final kolkataByZone = {for (final time in fromKolkata) time.zone: time};
      expect(kolkataByZone['America/New_York']!.localTime.day, 14);
      expect(kolkataByZone['America/New_York']!.localTime.hour, 22);
      expect(kolkataByZone['America/New_York']!.localTime.minute, 30);
      expect(kolkataByZone['America/New_York']!.isBusinessHours, isFalse);
      expect(kolkataByZone['Asia/Tokyo']!.localTime.hour, 12);
      expect(kolkataByZone['Asia/Tokyo']!.localTime.minute, 30);
      expect(kolkataByZone['Asia/Tokyo']!.isBusinessHours, isTrue);
      expect(kolkataByZone['Europe/London']!.localTime.hour, 3);
      expect(kolkataByZone['Europe/London']!.isBusinessHours, isFalse);

      final weekend = participantTimes(
        baseWallTime: DateTime.utc(2026, 1, 17, 14, 0),
        baseZone: 'UTC',
        zones: const ['UTC', 'America/New_York', 'Asia/Kolkata'],
      );
      expect(weekend.every((time) => !time.isBusinessHours), isTrue);
      expect(businessHoursCount(weekend), 0);

      for (final entry in {
        DateTime.utc(2026, 1, 15, 8, 59): false,
        DateTime.utc(2026, 1, 15, 9, 0): true,
        DateTime.utc(2026, 1, 15, 16, 59): true,
        DateTime.utc(2026, 1, 15, 17, 0): false,
      }.entries) {
        final single = participantTimes(
          baseWallTime: entry.key,
          baseZone: 'UTC',
          zones: const ['UTC'],
        );
        expect(single.single.isBusinessHours, entry.value);
      }

      expect(
        participantTimes(
          baseWallTime: DateTime.utc(2026, 1, 15),
          baseZone: 'UTC',
          zones: const [],
        ),
        isEmpty,
      );
      expect(
        () => participantTimes(
          baseWallTime: DateTime.utc(2026, 1, 15),
          baseZone: 'UTC',
          zones: const ['Mars/Base'],
        ),
        throwsArgumentError,
      );
    });
  });

  group('CSV Join', () {
    test('joins CSV tables with inner and left joins on a key column', () {
      const left = 'id,name\n1,Alice\n2,Bob';
      const right = 'id,city\n2,Paris\n3,Rome';
      expect(
        joinCsvTables(left, right, key: 'id'),
        'id,name,city\n2,Bob,Paris',
      );
      expect(
        joinCsvTables(left, right, key: 'id', joinType: 'left'),
        'id,name,city\n1,Alice,\n2,Bob,Paris',
      );
      expect(
        joinCsvTables(left, 'id,tag\n1,a\n1,b', key: 'id'),
        'id,name,tag\n1,Alice,a\n1,Alice,b',
      );
      expect(
        joinCsvTables(left, 'city,id\nParis,2', key: 'id'),
        'id,name,city\n2,Bob,Paris',
      );
      expect(
        joinCsvTables('id,name\n1,Alice', 'id,name\n1,AliceRight', key: 'id'),
        'id,name,name_right\n1,Alice,AliceRight',
      );
      expect(
        joinCsvTables(
          'id,note\n1,"hello, world"',
          'id,city\n1,Paris',
          key: 'id',
        ),
        'id,note,city\n1,"hello, world",Paris',
      );
      expect(
        joinCsvTables(
          'id;name\n1;Alice\n2;Bob',
          'id;city\n2;Paris',
          key: 'id',
          delimiter: ';',
        ),
        'id;name;city\n2;Bob;Paris',
      );
      expect(
        joinCsvTables(
          'id,name\n\n1,Alice\n2,Bob',
          'id,city\n2,Paris',
          key: 'id',
        ),
        'id,name,city\n2,Bob,Paris',
      );

      expect(() => joinCsvTables('', right, key: 'id'), throwsFormatException);
      expect(() => joinCsvTables(left, '', key: 'id'), throwsFormatException);
      expect(
        () => joinCsvTables(left, right, key: 'missing'),
        throwsFormatException,
      );
      expect(
        () => joinCsvTables(left, right, key: 'id', joinType: 'outer'),
        throwsArgumentError,
      );
      expect(
        () => joinCsvTables(left, right, key: 'id', delimiter: ''),
        throwsArgumentError,
      );
      expect(() => joinCsvTables(left, right, key: '  '), throwsArgumentError);
      expect(
        () => joinCsvTables('id,name\n"x,1', right, key: 'id'),
        throwsFormatException,
      );
    });
  });

  group('Basic Auth Header Generator', () {
    test('builds RFC 7617 headers and validates credentials', () {
      expect(basicAuthHeader('user', 'pass'), 'Basic dXNlcjpwYXNz');
      expect(
        basicAuthHeader('Aladdin', 'open sesame'),
        'Basic QWxhZGRpbjpvcGVuIHNlc2FtZQ==',
      );
      expect(basicAuthHeader('user', ''), 'Basic dXNlcjo=');
      expect(
        basicAuthHeader('user', 'päss'),
        'Basic ${base64Encode(utf8.encode('user:päss'))}',
      );
      expect(() => basicAuthHeader('', 'pass'), throwsArgumentError);
      expect(() => basicAuthHeader('us:er', 'pass'), throwsArgumentError);
    });
  });

  group('Image Halftone', () {
    test('renders halftone dots and preserves alpha', () {
      img.Image solid(int r, int g, int b, {int alpha = 255}) {
        final image = img.Image(width: 8, height: 8, numChannels: 4);
        for (var y = 0; y < 8; y++) {
          for (var x = 0; x < 8; x++) {
            image.setPixelRgba(x, y, r, g, b, alpha);
          }
        }
        return image;
      }

      final white = ImageHalftone.apply(solid(255, 255, 255), cellSize: 2);
      expect(white.getPixel(0, 0).r, 255);
      expect(white.getPixel(7, 7).g, 255);
      final black = ImageHalftone.apply(solid(0, 0, 0), cellSize: 2);
      expect(black.getPixel(0, 0).r, 0);
      expect(black.getPixel(7, 7).b, 0);

      final split = img.Image(width: 8, height: 8, numChannels: 4);
      for (var y = 0; y < 8; y++) {
        for (var x = 0; x < 8; x++) {
          final value = x < 4 ? 255 : 0;
          split.setPixelRgba(x, y, value, value, value, 200);
        }
      }
      final splitOut = ImageHalftone.apply(split, cellSize: 2);
      expect(splitOut.getPixel(0, 0).r, 255);
      expect(splitOut.getPixel(3, 7).r, 255);
      expect(splitOut.getPixel(4, 0).r, 0);
      expect(splitOut.getPixel(7, 7).r, 0);
      expect(splitOut.getPixel(0, 0).a, 200);
      expect(splitOut.getPixel(7, 7).a, 200);
      expect(split.getPixel(4, 0).r, 0);

      final grayCell = img.Image(width: 10, height: 10, numChannels: 4);
      for (var y = 0; y < 10; y++) {
        for (var x = 0; x < 10; x++) {
          grayCell.setPixelRgba(x, y, 128, 128, 128, 255);
        }
      }
      final dotted = ImageHalftone.apply(grayCell, cellSize: 10);
      expect(dotted.getPixel(4, 4).r, 0);
      expect(dotted.getPixel(0, 0).r, 255);

      expect(
        () => ImageHalftone.apply(grayCell, cellSize: 1),
        throwsArgumentError,
      );
      expect(
        () => ImageHalftone.apply(grayCell, cellSize: 21),
        throwsArgumentError,
      );
    });

    test('encodes halftone output and validates options', () {
      final source = img.Image(width: 8, height: 8, numChannels: 4);
      for (var y = 0; y < 8; y++) {
        for (var x = 0; x < 8; x++) {
          source.setPixelRgba(x, y, 255, 255, 255, 255);
        }
      }
      final pngSource = Uint8List.fromList(img.encodePng(source));
      final pngOutput = ImageHalftone.applyBytes(pngSource, cellSize: 4);
      final decodedPng = img.decodePng(pngOutput);
      expect(decodedPng, isNotNull);
      expect(decodedPng!.width, 8);
      expect(decodedPng.getPixel(0, 0).r, 255);
      final jpgOutput = ImageHalftone.applyBytes(
        pngSource,
        cellSize: 4,
        outputFormat: 'jpeg',
        jpegQuality: 85,
      );
      expect(img.decodeJpg(jpgOutput), isNotNull);
      expect(
        () => ImageHalftone.applyBytes(pngSource, cellSize: 1),
        throwsArgumentError,
      );
      expect(
        () => ImageHalftone.applyBytes(pngSource, outputFormat: 'gif'),
        throwsArgumentError,
      );
      expect(
        () => ImageHalftone.applyBytes(pngSource, jpegQuality: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageHalftone.applyBytes(pngSource, jpegQuality: 101),
        throwsArgumentError,
      );
      expect(
        () => ImageHalftone.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('Data Rate Converter', () {
    test('converts decimal and binary data rate units', () {
      expect(dataRateUnits.length, 11);
      expect(
        convertDataRate(value: 1, fromUnitId: 'mb-s', toUnitId: 'mbps'),
        closeTo(8, 1e-12),
      );
      expect(
        convertDataRate(value: 1, fromUnitId: 'mib-s', toUnitId: 'mbps'),
        closeTo(8.388608, 1e-12),
      );
      expect(
        convertDataRate(value: 100, fromUnitId: 'mbps', toUnitId: 'mb-s'),
        closeTo(12.5, 1e-12),
      );
      expect(
        convertDataRate(value: 1, fromUnitId: 'gbps', toUnitId: 'mb-s'),
        closeTo(125, 1e-12),
      );
      expect(
        convertDataRate(value: 1, fromUnitId: 'gb-s', toUnitId: 'gbps'),
        closeTo(8, 1e-12),
      );
      expect(
        convertDataRate(value: 1, fromUnitId: 'kb-s', toUnitId: 'bps'),
        closeTo(8000, 1e-12),
      );
      expect(
        convertDataRate(value: 1, fromUnitId: 'b-s', toUnitId: 'bps'),
        closeTo(8, 1e-12),
      );
      expect(
        convertDataRate(value: 1, fromUnitId: 'kib-s', toUnitId: 'bps'),
        closeTo(8192, 1e-12),
      );
      expect(
        convertDataRate(value: 1, fromUnitId: 'gib-s', toUnitId: 'mib-s'),
        closeTo(1024, 1e-12),
      );
      expect(
        convertDataRate(value: 1, fromUnitId: 'mib-s', toUnitId: 'kib-s'),
        closeTo(1024, 1e-12),
      );
      expect(
        convertDataRate(value: 0, fromUnitId: 'mbps', toUnitId: 'gbps'),
        0,
      );
      expect(
        () => convertDataRate(value: -1, fromUnitId: 'mbps', toUnitId: 'bps'),
        throwsArgumentError,
      );
      expect(
        () => convertDataRate(
          value: double.nan,
          fromUnitId: 'mbps',
          toUnitId: 'bps',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertDataRate(
          value: double.infinity,
          fromUnitId: 'mbps',
          toUnitId: 'bps',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertDataRate(value: 1, fromUnitId: 'nope', toUnitId: 'bps'),
        throwsArgumentError,
      );
      expect(
        () => convertDataRate(value: 1, fromUnitId: 'mbps', toUnitId: 'nope'),
        throwsArgumentError,
      );
    });

    test('formats data rate values', () {
      expect(formatDataRate(0), '0');
      expect(formatDataRate(1), '1');
      expect(formatDataRate(1.5), '1.5');
      expect(formatDataRate(123.456789), '123.4568');
      expect(formatDataRate(1e-5), '1e-5');
      expect(formatDataRate(1 / 1e9), '1e-9');
      expect(formatDataRate(1e12), '1e+12');
      expect(formatDataRate(double.nan), '');
      expect(formatDataRate(double.infinity), '');
    });
  });

  group('Markdown to Plain Text', () {
    test('strips Markdown syntax while preserving content', () {
      final input = [
        '# Heading',
        '',
        'This is **bold**, *italic*, ~~old~~, and `inline *code*`.',
        '',
        '- First item',
        '- [x] Done task',
        '',
        '> Quoted line',
        '',
        '---',
        '',
        '[Link](https://example.com) and ![Alt](img.png)',
        '',
        '| A | B |',
        '| --- | --- |',
        '| 1 | 2 |',
        '',
        '```dart',
        'final x = **not bold**;',
        '```',
        '',
        r'snake_case and \*literal\*',
        '',
        '<https://dexor.app>',
        '',
        '[ref][1]',
        '',
        '[1]: https://example.com',
        '',
      ].join('\n');
      final expected = [
        'Heading',
        '',
        'This is bold, italic, old, and inline *code*.',
        '',
        'First item',
        'Done task',
        '',
        'Quoted line',
        '',
        'Link and Alt',
        '',
        'A B',
        '1 2',
        '',
        'final x = **not bold**;',
        '',
        'snake_case and *literal*',
        '',
        'https://dexor.app',
        '',
        'ref',
      ].join('\n');
      expect(markdownToPlainText(input), expected);
      expect(markdownToPlainText(''), '');
      expect(markdownToPlainText('   \n\n  '), '');
      expect(
        markdownToPlainText('1. Ordered\r\n2. Another'),
        'Ordered\nAnother',
      );
      expect(markdownToPlainText('## Sub **title**'), 'Sub title');
      expect(markdownToPlainText('__strong__ and _em_'), 'strong and em');
    });
  });

  group('HTML to JSX Converter', () {
    test('converts tags, attributes, styles, and events to JSX', () {
      final input = [
        '<div class="card" id="main">',
        '  <label for="email">Email</label>',
        '  <input id="email" type="email" required disabled>',
        '  <br>',
        '  <img src="a.png" alt="A">',
        '</div>',
      ].join('\n');
      final expected = [
        '<div className="card" id="main">',
        '  <label htmlFor="email">Email</label>',
        '  <input id="email" type="email" required disabled />',
        '  <br />',
        '  <img src="a.png" alt="A" />',
        '</div>',
      ].join('\n');
      expect(convertHtmlToJsx(input), expected);

      expect(
        convertHtmlToJsx(
          '<button class="btn" style="background-color: #fff; margin-top: 8px" '
          'onclick="save()" data-id="1" aria-label="Save">Save</button>',
        ),
        '<button className="btn" '
        "style={{ backgroundColor: '#fff', marginTop: '8px' }} "
        'onClick={() => { save() }} data-id="1" aria-label="Save">Save</button>',
      );
      expect(
        convertHtmlToJsx(
          '<div tabindex="0" hidden="hidden" readonly="readonly" '
          'style="">x</div>',
        ),
        '<div tabIndex={0} hidden readOnly>x</div>',
      );
      expect(
        convertHtmlToJsx('<input disabled="false">'),
        '<input disabled={false} />',
      );
      expect(
        convertHtmlToJsx('<input disabled="disabled">'),
        '<input disabled />',
      );
    });

    test('handles comments, doctype, text braces, style tags, and SVG', () {
      expect(
        convertHtmlToJsx('<!DOCTYPE html>\n<!-- note -->\n<p>Hello {name}</p>'),
        '{/* note */}\n<p>Hello &#123;name&#125;</p>',
      );
      expect(
        convertHtmlToJsx('<style>body { color: red; }</style>'),
        '<style>{`body { color: red; }`}</style>',
      );
      expect(
        convertHtmlToJsx(
          '<svg viewBox="0 0 10 10"><line stroke-width="2" '
          'xlink:href="#a"/></svg>',
        ),
        '<svg viewBox="0 0 10 10"><line strokeWidth="2" '
        'xlinkHref="#a" /></svg>',
      );
      expect(convertHtmlToJsx(''), '');
      expect(convertHtmlToJsx('   '), '');
      expect(convertHtmlToJsx('<p>a &amp; b</p>'), '<p>a &amp; b</p>');
    });
  });

  group('Image Invert', () {
    test('inverts RGB channels and preserves or inverts alpha', () {
      final source = img.Image(width: 2, height: 1, numChannels: 4);
      source.setPixelRgba(0, 0, 10, 20, 30, 40);
      source.setPixelRgba(1, 0, 255, 0, 128, 255);
      final inverted = ImageInvert.apply(source);
      final first = inverted.getPixel(0, 0);
      expect(first.r, 245);
      expect(first.g, 235);
      expect(first.b, 225);
      expect(first.a, 40);
      final second = inverted.getPixel(1, 0);
      expect(second.r, 0);
      expect(second.g, 255);
      expect(second.b, 127);
      expect(second.a, 255);
      expect(source.getPixel(0, 0).r, 10);

      final withAlpha = ImageInvert.apply(source, includeAlpha: true);
      expect(withAlpha.getPixel(0, 0).a, 215);
      expect(withAlpha.getPixel(1, 0).a, 0);
    });

    test('encodes inverted images and validates options', () {
      final source = img.Image(width: 2, height: 2, numChannels: 4);
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 2; x++) {
          source.setPixelRgba(x, y, 255, 255, 255, 255);
        }
      }
      final png = Uint8List.fromList(img.encodePng(source));
      final invertedPng = ImageInvert.applyBytes(png);
      final decoded = img.decodePng(invertedPng);
      expect(decoded, isNotNull);
      expect(decoded!.getPixel(0, 0).r, 0);
      expect(decoded.getPixel(1, 1).a, 255);
      final jpg = ImageInvert.applyBytes(
        png,
        outputFormat: 'jpeg',
        jpegQuality: 80,
      );
      expect(img.decodeJpg(jpg), isNotNull);
      expect(
        () => ImageInvert.applyBytes(png, outputFormat: 'gif'),
        throwsArgumentError,
      );
      expect(
        () => ImageInvert.applyBytes(png, jpegQuality: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageInvert.applyBytes(png, jpegQuality: 101),
        throwsArgumentError,
      );
      expect(
        () => ImageInvert.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('Data Size Converter', () {
    test('converts decimal and binary data size units', () {
      expect(dataSizeUnits.length, 12);
      expect(
        convertDataSize(value: 1, fromUnitId: 'mb', toUnitId: 'kb'),
        closeTo(1000, 1e-9),
      );
      expect(
        convertDataSize(value: 1, fromUnitId: 'mb', toUnitId: 'byte'),
        closeTo(1000000, 1e-9),
      );
      expect(
        convertDataSize(value: 1, fromUnitId: 'mb', toUnitId: 'bit'),
        closeTo(8000000, 1e-9),
      );
      expect(
        convertDataSize(value: 1, fromUnitId: 'mb', toUnitId: 'mib'),
        closeTo(0.95367431640625, 1e-9),
      );
      expect(
        convertDataSize(value: 1, fromUnitId: 'mib', toUnitId: 'kib'),
        closeTo(1024, 1e-9),
      );
      expect(
        convertDataSize(value: 1, fromUnitId: 'gib', toUnitId: 'mib'),
        closeTo(1024, 1e-9),
      );
      expect(
        convertDataSize(value: 1, fromUnitId: 'tib', toUnitId: 'gib'),
        closeTo(1024, 1e-9),
      );
      expect(
        convertDataSize(value: 1, fromUnitId: 'pb', toUnitId: 'tb'),
        closeTo(1000, 1e-9),
      );
      expect(
        convertDataSize(value: 1, fromUnitId: 'pib', toUnitId: 'tib'),
        closeTo(1024, 1e-9),
      );
      expect(
        convertDataSize(value: 1, fromUnitId: 'byte', toUnitId: 'bit'),
        closeTo(8, 1e-9),
      );
      expect(
        convertDataSize(value: 1, fromUnitId: 'bit', toUnitId: 'byte'),
        closeTo(0.125, 1e-9),
      );
      expect(
        convertDataSize(value: 1, fromUnitId: 'kib', toUnitId: 'byte'),
        closeTo(1024, 1e-9),
      );
      expect(
        convertDataSize(value: 1, fromUnitId: 'gb', toUnitId: 'tb'),
        closeTo(0.001, 1e-12),
      );
      expect(convertDataSize(value: 0, fromUnitId: 'gb', toUnitId: 'bit'), 0);
      expect(
        () => convertDataSize(value: -1, fromUnitId: 'mb', toUnitId: 'kb'),
        throwsArgumentError,
      );
      expect(
        () => convertDataSize(
          value: double.nan,
          fromUnitId: 'mb',
          toUnitId: 'kb',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertDataSize(
          value: double.infinity,
          fromUnitId: 'mb',
          toUnitId: 'kb',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertDataSize(value: 1, fromUnitId: 'nope', toUnitId: 'kb'),
        throwsArgumentError,
      );
      expect(
        () => convertDataSize(value: 1, fromUnitId: 'mb', toUnitId: 'nope'),
        throwsArgumentError,
      );
    });

    test('formats data size values', () {
      expect(formatDataSize(0), '0');
      expect(formatDataSize(1), '1');
      expect(formatDataSize(1.5), '1.5');
      expect(formatDataSize(1024), '1024');
      expect(formatDataSize(123.456789), '123.4568');
      expect(formatDataSize(1e-5), '1e-5');
      expect(formatDataSize(1 / 1e9), '1e-9');
      expect(formatDataSize(1e21), '1e+21');
      expect(formatDataSize(double.nan), '');
      expect(formatDataSize(double.infinity), '');
    });
  });

  group('Subtitle Converter', () {
    test('converts SRT to WebVTT and back', () {
      final srt = [
        '1',
        '00:00:01,000 --> 00:00:04,000',
        'Hello',
        '',
        '2',
        '00:00:05,500 --> 00:00:08,250',
        '<i>Second</i>',
        'line two',
        '',
      ].join('\r\n');
      final vtt = [
        'WEBVTT',
        '',
        '00:00:01.000 --> 00:00:04.000',
        'Hello',
        '',
        '00:00:05.500 --> 00:00:08.250',
        '<i>Second</i>',
        'line two',
      ].join('\n');
      expect(srtToVtt(srt), vtt);
      final roundTrip = [
        '1',
        '00:00:01,000 --> 00:00:04,000',
        'Hello',
        '',
        '2',
        '00:00:05,500 --> 00:00:08,250',
        '<i>Second</i>',
        'line two',
      ].join('\n');
      expect(vttToSrt(vtt), roundTrip);
      expect(vttToSrt(srtToVtt(roundTrip)), roundTrip);
      expect(srtToVtt(''), '');
      expect(vttToSrt(''), '');
      expect(vttToSrt('WEBVTT'), '');
      expect(
        srtToVtt('\uFEFF1\n00:00:01.000 --> 00:00:02.000\nHi'),
        ['WEBVTT', '', '00:00:01.000 --> 00:00:02.000', 'Hi'].join('\n'),
      );
    });

    test('handles VTT headers, notes, styles, settings, and markup', () {
      final vtt = [
        'WEBVTT',
        'Kind: captions',
        'Language: en',
        '',
        'NOTE comment',
        'line two',
        '',
        'cue-id',
        '00:01.250 --> 01:02.500 align:start position:10%',
        '<v Speaker>Hi <c.yellow>there</c></v>',
        '',
        'STYLE',
        '::cue { color: red; }',
        '',
        '00:00:00.000 --> 00:00:01.000',
        'Line <00:00:00.500>timed',
      ].join('\n');
      final srt = [
        '1',
        '00:00:01,250 --> 00:01:02,500',
        'Hi there',
        '',
        '2',
        '00:00:00,000 --> 00:00:01,000',
        'Line timed',
      ].join('\n');
      expect(vttToSrt(vtt), srt);
      final cues = parseSubtitleCues(vtt);
      expect(cues.length, 2);
      expect(cues.first.startMs, 1250);
      expect(cues.first.endMs, 62500);
      expect(formatSrtTimestamp(3723004), '01:02:03,004');
      expect(formatVttTimestamp(3723004), '01:02:03.004');
    });

    test('rejects invalid subtitle blocks and timestamps', () {
      expect(() => srtToVtt('not a subtitle'), throwsFormatException);
      expect(
        () => srtToVtt('1\n00:00:05,000 --> 00:00:04,000\ntext'),
        throwsFormatException,
      );
      expect(
        () => srtToVtt('1\n00:99:05,000 --> 00:00:04,000\ntext'),
        throwsFormatException,
      );
      expect(
        () => vttToSrt(
          'WEBVTT\n\n00:00:01.000 --> 00:00:02.000\nx\n\n'
          'WEBVTT\n00:00:05.000 --> 00:00:04.000\ny',
        ),
        throwsFormatException,
      );
      expect(() => srtToVtt('1\nbad --> time\ntext'), throwsFormatException);
      expect(
        () => srtToVtt('1\n00:00:01,000 --> 00:00:02,000\nx\n\nplain'),
        throwsFormatException,
      );
    });
  });

  group('CSS Box Shadow Generator', () {
    test('builds box-shadow CSS with inset and formatting options', () {
      expect(
        buildBoxShadowCss(const BoxShadowSpec()),
        '0px 4px 12px 0px rgba(0, 0, 0, 0.25)',
      );
      expect(
        buildBoxShadowCss(
          const BoxShadowSpec(
            offsetX: 2,
            offsetY: -4,
            blurRadius: 8.5,
            spreadRadius: 1,
            color: 'rgba(0, 0, 0, 0.5)',
            inset: true,
          ),
        ),
        'inset 2px -4px 8.5px 1px rgba(0, 0, 0, 0.5)',
      );
      expect(
        buildBoxShadowCss(
          const BoxShadowSpec(
            offsetX: -0.0,
            offsetY: 0,
            blurRadius: 0,
            spreadRadius: -2,
            color: '  #000  ',
          ),
        ),
        '0px 0px 0px -2px #000',
      );
      expect(
        buildBoxShadowCss(const BoxShadowSpec(offsetX: 1.234, color: '#fff')),
        '1.23px 4px 12px 0px #fff',
      );
      expect(
        () => buildBoxShadowCss(const BoxShadowSpec(blurRadius: -1)),
        throwsArgumentError,
      );
      expect(
        () => buildBoxShadowCss(const BoxShadowSpec(offsetX: double.nan)),
        throwsArgumentError,
      );
      expect(
        () => buildBoxShadowCss(const BoxShadowSpec(offsetY: double.infinity)),
        throwsArgumentError,
      );
      expect(
        () => buildBoxShadowCss(const BoxShadowSpec(spreadRadius: double.nan)),
        throwsArgumentError,
      );
      expect(
        () => buildBoxShadowCss(const BoxShadowSpec(color: '   ')),
        throwsArgumentError,
      );
    });
  });

  group('Text Summarizer', () {
    test('splits sentences across punctuation, abbreviations, and lines', () {
      expect(splitTextSentences('Hello world. How are you? Great!\nNew line'), [
        'Hello world.',
        'How are you?',
        'Great!',
        'New line',
      ]);
      expect(splitTextSentences('Dr. Smith went home. He slept.'), [
        'Dr. Smith went home.',
        'He slept.',
      ]);
      expect(splitTextSentences('  Spaced   out.  '), ['Spaced out.']);
      expect(splitTextSentences(''), isEmpty);
    });

    test('selects high-frequency sentences in original order', () {
      const text =
          'Cats are popular pets that live in many homes around the world. '
          'Quantum computing uses qubits for complex calculations. '
          'Cats chase mice and enjoy sleeping in sunny spots. '
          'Bananas grow in tropical climates and are a common snack. '
          'Quantum algorithms use qubits and quantum gates for complex tasks.';
      const expectedTwo =
          'Quantum computing uses qubits for complex calculations. '
          'Quantum algorithms use qubits and quantum gates for complex tasks.';
      expect(summarizeText(text, maxSentences: 2), expectedTwo);
      expect(
        summarizeText(text, maxSentences: 1),
        'Quantum algorithms use qubits and quantum gates for complex tasks.',
      );
      expect(
        summarizeText('Hello world. This is a test.', maxSentences: 3),
        'Hello world. This is a test.',
      );
      expect(summarizeText('One. Two. Three.', maxSentences: 2), 'One. Two.');
      expect(
        summarizeText('The and or. A an the.', maxSentences: 1),
        'The and or.',
      );
      expect(summarizeText(''), '');
      expect(summarizeText('   '), '');
      expect(
        () => summarizeText('Some text.', maxSentences: 0),
        throwsArgumentError,
      );
    });
  });

  group('Image Color Balance', () {
    test('shifts RGB gains and clamps values while preserving alpha', () {
      final source = img.Image(width: 2, height: 1, numChannels: 4);
      source.setPixelRgba(0, 0, 100, 100, 100, 128);
      source.setPixelRgba(1, 0, 200, 200, 200, 255);
      final balanced = ImageColorBalance.apply(
        source,
        red: 50,
        green: -50,
        blue: -100,
      );
      final first = balanced.getPixel(0, 0);
      expect(first.r, 150);
      expect(first.g, 50);
      expect(first.b, 0);
      expect(first.a, 128);
      final second = balanced.getPixel(1, 0);
      expect(second.r, 255);
      expect(second.g, 100);
      expect(second.b, 0);
      expect(second.a, 255);
      expect(source.getPixel(0, 0).r, 100);

      final neutral = ImageColorBalance.apply(source);
      expect(neutral.getPixel(0, 0).r, 100);
      expect(neutral.getPixel(0, 0).a, 128);
    });

    test('encodes balanced images and validates options', () {
      final source = img.Image(width: 2, height: 2, numChannels: 4);
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 2; x++) {
          source.setPixelRgba(x, y, 100, 100, 100, 255);
        }
      }
      final png = Uint8List.fromList(img.encodePng(source));
      final balancedPng = ImageColorBalance.applyBytes(png, red: 20);
      final decoded = img.decodePng(balancedPng);
      expect(decoded, isNotNull);
      expect(decoded!.getPixel(0, 0).r, 120);
      expect(decoded.getPixel(0, 0).g, 100);
      final jpg = ImageColorBalance.applyBytes(
        png,
        blue: 10,
        outputFormat: 'jpeg',
        jpegQuality: 80,
      );
      expect(img.decodeJpg(jpg), isNotNull);
      expect(
        () => ImageColorBalance.applyBytes(png, red: -101),
        throwsArgumentError,
      );
      expect(
        () => ImageColorBalance.applyBytes(png, green: 101),
        throwsArgumentError,
      );
      expect(
        () => ImageColorBalance.applyBytes(png, blue: double.nan),
        throwsArgumentError,
      );
      expect(
        () => ImageColorBalance.applyBytes(png, outputFormat: 'gif'),
        throwsArgumentError,
      );
      expect(
        () => ImageColorBalance.applyBytes(png, jpegQuality: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageColorBalance.applyBytes(png, jpegQuality: 101),
        throwsArgumentError,
      );
      expect(
        () => ImageColorBalance.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('Speed Converter', () {
    test('converts metric, imperial, nautical, and Mach speeds', () {
      expect(speedConversionUnits.length, 6);
      expect(
        convertSpeed(value: 100, fromUnitId: 'kmh', toUnitId: 'mps'),
        closeTo(27.7777777778, 1e-6),
      );
      expect(
        convertSpeed(value: 100, fromUnitId: 'kmh', toUnitId: 'mph'),
        closeTo(62.137119, 1e-4),
      );
      expect(
        convertSpeed(value: 1, fromUnitId: 'mph', toUnitId: 'kmh'),
        closeTo(1.609344, 1e-6),
      );
      expect(
        convertSpeed(value: 1, fromUnitId: 'mps', toUnitId: 'kmh'),
        closeTo(3.6, 1e-9),
      );
      expect(
        convertSpeed(value: 1, fromUnitId: 'mps', toUnitId: 'fts'),
        closeTo(3.280839895, 1e-6),
      );
      expect(
        convertSpeed(value: 1, fromUnitId: 'knots', toUnitId: 'kmh'),
        closeTo(1.852, 1e-9),
      );
      expect(
        convertSpeed(value: 1, fromUnitId: 'mps', toUnitId: 'knots'),
        closeTo(1.943844492, 1e-6),
      );
      expect(
        convertSpeed(value: 1, fromUnitId: 'mach', toUnitId: 'mps'),
        closeTo(340.29, 1e-9),
      );
      expect(
        convertSpeed(value: 1, fromUnitId: 'mach', toUnitId: 'kmh'),
        closeTo(1225.044, 1e-6),
      );
      expect(convertSpeed(value: 0, fromUnitId: 'mps', toUnitId: 'mach'), 0);
      expect(
        () => convertSpeed(value: -1, fromUnitId: 'kmh', toUnitId: 'mps'),
        throwsArgumentError,
      );
      expect(
        () =>
            convertSpeed(value: double.nan, fromUnitId: 'kmh', toUnitId: 'mps'),
        throwsArgumentError,
      );
      expect(
        () => convertSpeed(
          value: double.infinity,
          fromUnitId: 'kmh',
          toUnitId: 'mps',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertSpeed(value: 1, fromUnitId: 'nope', toUnitId: 'mps'),
        throwsArgumentError,
      );
      expect(
        () => convertSpeed(value: 1, fromUnitId: 'kmh', toUnitId: 'nope'),
        throwsArgumentError,
      );
    });

    test('formats speed values', () {
      expect(formatSpeed(0), '0');
      expect(formatSpeed(1), '1');
      expect(formatSpeed(1.5), '1.5');
      expect(formatSpeed(123.456789), '123.4568');
      expect(formatSpeed(1e-5), '1e-5');
      expect(formatSpeed(1 / 1e9), '1e-9');
      expect(formatSpeed(1e12), '1e+12');
      expect(formatSpeed(double.nan), '');
      expect(formatSpeed(double.infinity), '');
    });
  });

  group('Sunrise & Sunset Calculator', () {
    test('calculates sunrise, sunset, solar noon, and day length', () {
      final equinox = calculateSunriseSunset(
        date: DateTime(2024, 3, 20),
        latitude: 0,
        longitude: 0,
      );
      expect(equinox.status, 'normal');
      expect(equinox.isPolar, isFalse);
      expect(equinox.sunriseLabel, '06:05');
      expect(equinox.sunsetLabel, '18:11');
      expect(equinox.solarNoonLabel, '12:08');
      expect(equinox.dayLengthLabel, '12h 7m');
      expect(equinox.dayLengthMinutes, closeTo(726.66, 0.1));

      final nycSummer = calculateSunriseSunset(
        date: DateTime(2024, 6, 21),
        latitude: 40.7128,
        longitude: -74.006,
        timezoneOffsetHours: -4,
      );
      expect(nycSummer.sunriseLabel, '05:25');
      expect(nycSummer.sunsetLabel, '20:30');
      expect(nycSummer.solarNoonLabel, '12:58');
      expect(nycSummer.dayLengthLabel, '15h 6m');

      final shifted = calculateSunriseSunset(
        date: DateTime(2024, 3, 20),
        latitude: 0,
        longitude: 0,
        timezoneOffsetHours: 2,
      );
      expect(shifted.sunriseLabel, '08:05');
      expect(shifted.sunsetLabel, '20:11');
      expect(shifted.solarNoonLabel, '14:08');
      expect(shifted.dayLengthLabel, '12h 7m');
      expect(formatClockMinutes(-30), '23:30');
      expect(formatClockMinutes(1445), '00:05');
      expect(formatClockMinutes(1439.6), '00:00');
      expect(formatDayLength(0), '0m');
      expect(formatDayLength(65), '1h 5m');
      expect(formatDayLength(1440), '24h 0m');
    });

    test('handles polar day, polar night, poles, and validation', () {
      final northPolarDay = calculateSunriseSunset(
        date: DateTime(2024, 6, 21),
        latitude: 80,
        longitude: 0,
      );
      expect(northPolarDay.status, 'polar-day');
      expect(northPolarDay.isPolarDay, isTrue);
      expect(northPolarDay.isPolarNight, isFalse);
      expect(northPolarDay.sunriseLabel, '—');
      expect(northPolarDay.sunsetLabel, '—');
      expect(northPolarDay.dayLengthLabel, '24h 0m');
      expect(northPolarDay.solarNoonLabel, '12:02');

      final northPolarNight = calculateSunriseSunset(
        date: DateTime(2024, 1, 1),
        latitude: 80,
        longitude: 0,
      );
      expect(northPolarNight.status, 'polar-night');
      expect(northPolarNight.isPolarNight, isTrue);
      expect(northPolarNight.dayLengthLabel, '0m');
      expect(northPolarNight.solarNoonLabel, '12:03');

      final southPolarNight = calculateSunriseSunset(
        date: DateTime(2024, 6, 21),
        latitude: -80,
        longitude: 0,
      );
      expect(southPolarNight.status, 'polar-night');
      final southPolarDay = calculateSunriseSunset(
        date: DateTime(2024, 12, 21),
        latitude: -80,
        longitude: 0,
      );
      expect(southPolarDay.status, 'polar-day');

      final northPoleJune = calculateSunriseSunset(
        date: DateTime(2024, 6, 21),
        latitude: 90,
        longitude: 0,
      );
      expect(northPoleJune.status, 'polar-day');
      final northPoleJan = calculateSunriseSunset(
        date: DateTime(2024, 1, 1),
        latitude: 90,
        longitude: 0,
      );
      expect(northPoleJan.status, 'polar-night');
      final southPoleJune = calculateSunriseSunset(
        date: DateTime(2024, 6, 21),
        latitude: -90,
        longitude: 0,
      );
      expect(southPoleJune.status, 'polar-night');
      final southPoleDec = calculateSunriseSunset(
        date: DateTime(2024, 12, 21),
        latitude: -90,
        longitude: 0,
      );
      expect(southPoleDec.status, 'polar-day');

      expect(
        () => calculateSunriseSunset(
          date: DateTime(2024),
          latitude: 90.1,
          longitude: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateSunriseSunset(
          date: DateTime(2024),
          latitude: -90.1,
          longitude: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateSunriseSunset(
          date: DateTime(2024),
          latitude: double.nan,
          longitude: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateSunriseSunset(
          date: DateTime(2024),
          latitude: 0,
          longitude: 180.1,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateSunriseSunset(
          date: DateTime(2024),
          latitude: 0,
          longitude: -180.1,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateSunriseSunset(
          date: DateTime(2024),
          latitude: 0,
          longitude: 0,
          timezoneOffsetHours: 14.1,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateSunriseSunset(
          date: DateTime(2024),
          latitude: 0,
          longitude: 0,
          timezoneOffsetHours: -14.1,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateSunriseSunset(
          date: DateTime(2024),
          latitude: 0,
          longitude: 0,
          timezoneOffsetHours: double.infinity,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Color Shades Generator', () {
    test('generates a 50-900 tint and shade scale', () {
      final shades = generateColorShades('#3366FF');
      expect(shades.map((shade) => shade.step).toList(), colorShadeSteps);
      expect(shades.map((shade) => shade.hex).toList(), [
        '#EFF3FF',
        '#DAE3FF',
        '#B6C8FF',
        '#91ACFF',
        '#648BFF',
        '#3366FF',
        '#2C58DB',
        '#2549B8',
        '#1E3B94',
        '#162D70',
      ]);
      expect(generateColorShades(' #3366ff ')[5].hex, '#3366FF');
      expect(generateColorShades('rgb(51, 102, 255)')[5].hex, '#3366FF');
      expect(generateColorShades('#abc')[5].hex, '#AABBCC');
      final black = generateColorShades('#000000');
      expect(black.first.hex, '#EBEBEB');
      expect(black.last.hex, '#000000');
      final white = generateColorShades('#FFFFFF');
      expect(white.first.hex, '#FFFFFF');
      expect(white.last.hex, '#707070');
      expect(() => generateColorShades(''), throwsFormatException);
      expect(() => generateColorShades('not-a-color'), throwsFormatException);
      expect(() => generateColorShades('#12345'), throwsFormatException);
      expect(() => generateColorShades('#GGGGGG'), throwsFormatException);
    });
  });

  group('CSP Header Generator', () {
    test('builds policies, upgrades, and meta tags', () {
      const directives = {
        'default-src': "'self'",
        'script-src': "'self' https://cdn.example.com",
        'style-src': "'self' 'unsafe-inline'",
        'img-src': "'self' data:",
      };
      const policy =
          "default-src 'self'; script-src 'self' https://cdn.example.com; "
          "style-src 'self' 'unsafe-inline'; img-src 'self' data:";
      expect(buildContentSecurityPolicy(directives), policy);
      expect(
        buildContentSecurityPolicy(directives, upgradeInsecureRequests: true),
        '$policy; upgrade-insecure-requests',
      );
      expect(
        buildContentSecurityPolicy({
          'default-src': "  'self'  ",
          'img-src': '   ',
          'script-src': "'self'",
        }),
        "default-src 'self'; script-src 'self'",
      );
      expect(buildContentSecurityPolicy(const {}), '');
      expect(buildContentSecurityPolicy({'default-src': '  '}), '');
      expect(
        buildContentSecurityPolicy(const {}, upgradeInsecureRequests: true),
        'upgrade-insecure-requests',
      );
      expect(
        buildCspMetaTag(policy),
        '<meta http-equiv="Content-Security-Policy" content="$policy">',
      );
      expect(buildCspMetaTag('   '), '');
      expect(
        buildCspMetaTag('default-src "self"'),
        '<meta http-equiv="Content-Security-Policy" '
        'content="default-src &quot;self&quot;">',
      );
      expect(
        () => buildContentSecurityPolicy({'Bad Name': "'self'"}),
        throwsArgumentError,
      );
      expect(
        () => buildContentSecurityPolicy({'default_src': "'self'"}),
        throwsArgumentError,
      );
      expect(
        () => buildContentSecurityPolicy({'': "'self'"}),
        throwsArgumentError,
      );
      expect(
        () => buildContentSecurityPolicy({
          'default-src': "'self'\nscript-src 'unsafe-eval'",
        }),
        throwsArgumentError,
      );
      expect(
        () => buildContentSecurityPolicy({'default-src': 'a\rb'}),
        throwsArgumentError,
      );
    });
  });

  group('Conventional Commit Builder', () {
    test('formats headers, bodies, footers, and breaking changes', () {
      expect(conventionalCommitTypes.length, 11);
      expect(
        buildConventionalCommit(
          type: 'feat',
          scope: 'ui',
          description: 'add button',
        ),
        'feat(ui): add button',
      );
      expect(
        buildConventionalCommit(type: 'fix', description: 'crash on start'),
        'fix: crash on start',
      );
      expect(
        buildConventionalCommit(
          type: 'feat',
          scope: 'api',
          description: 'remove endpoint',
          body: 'Drop legacy route.',
          footer: 'Refs: #12',
          breakingChange: true,
          breakingDescription: 'Endpoint removed',
        ),
        'feat(api)!: remove endpoint\n\n'
        'Drop legacy route.\n\n'
        'BREAKING CHANGE: Endpoint removed\n'
        'Refs: #12',
      );
      expect(
        buildConventionalCommit(
          type: 'FEAT',
          scope: '  ui  ',
          description: '  add  ',
          body: '  ',
          footer: '  ',
        ),
        'feat(ui): add',
      );
      expect(
        buildConventionalCommit(
          type: 'refactor',
          description: 'change internals',
          breakingChange: true,
        ),
        'refactor!: change internals\n\n'
        'BREAKING CHANGE: change internals',
      );
      expect(
        buildConventionalCommit(
          type: 'docs',
          description: 'update guide',
          footer: 'Refs: #1',
        ),
        'docs: update guide\n\nRefs: #1',
      );
      expect(
        () => buildConventionalCommit(type: 'wip', description: 'test'),
        throwsArgumentError,
      );
      expect(
        () => buildConventionalCommit(type: 'feat', description: '   '),
        throwsArgumentError,
      );
      expect(
        () => buildConventionalCommit(type: 'feat', description: 'a\nb'),
        throwsArgumentError,
      );
      expect(
        () => buildConventionalCommit(
          type: 'feat',
          scope: 'my scope',
          description: 'test',
        ),
        throwsArgumentError,
      );
      expect(
        () => buildConventionalCommit(
          type: 'feat',
          scope: '(x)',
          description: 'test',
        ),
        throwsArgumentError,
      );
      expect(
        () => buildConventionalCommit(
          type: 'feat',
          scope: 'a\nb',
          description: 'test',
        ),
        throwsArgumentError,
      );
    });
  });

  group('Pressure Converter', () {
    test('converts SI, metric, and imperial pressure units', () {
      expect(pressureConversionUnits.length, 10);
      expect(
        convertPressure(value: 1, fromUnitId: 'atm', toUnitId: 'pa'),
        closeTo(101325, 1e-9),
      );
      expect(
        convertPressure(value: 1, fromUnitId: 'atm', toUnitId: 'kpa'),
        closeTo(101.325, 1e-9),
      );
      expect(
        convertPressure(value: 1, fromUnitId: 'atm', toUnitId: 'bar'),
        closeTo(1.01325, 1e-9),
      );
      expect(
        convertPressure(value: 1, fromUnitId: 'atm', toUnitId: 'mbar'),
        closeTo(1013.25, 1e-9),
      );
      expect(
        convertPressure(value: 1, fromUnitId: 'atm', toUnitId: 'psi'),
        closeTo(14.6959487755, 1e-6),
      );
      expect(
        convertPressure(value: 1, fromUnitId: 'atm', toUnitId: 'torr'),
        closeTo(760, 1e-9),
      );
      expect(
        convertPressure(value: 1, fromUnitId: 'atm', toUnitId: 'mmhg'),
        closeTo(759.9998917256, 1e-6),
      );
      expect(
        convertPressure(value: 1, fromUnitId: 'atm', toUnitId: 'inhg'),
        closeTo(29.9212524019, 1e-6),
      );
      expect(
        convertPressure(value: 1, fromUnitId: 'bar', toUnitId: 'kpa'),
        closeTo(100, 1e-9),
      );
      expect(
        convertPressure(value: 1, fromUnitId: 'bar', toUnitId: 'psi'),
        closeTo(14.503773773, 1e-6),
      );
      expect(
        convertPressure(value: 1, fromUnitId: 'psi', toUnitId: 'pa'),
        closeTo(6894.757293168, 1e-9),
      );
      expect(
        convertPressure(value: 1, fromUnitId: 'mpa', toUnitId: 'bar'),
        closeTo(10, 1e-9),
      );
      expect(
        convertPressure(value: 1, fromUnitId: 'torr', toUnitId: 'pa'),
        closeTo(133.322368421, 1e-6),
      );
      expect(convertPressure(value: 0, fromUnitId: 'atm', toUnitId: 'psi'), 0);
      expect(
        () => convertPressure(value: -1, fromUnitId: 'atm', toUnitId: 'pa'),
        throwsArgumentError,
      );
      expect(
        () => convertPressure(
          value: double.nan,
          fromUnitId: 'atm',
          toUnitId: 'pa',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertPressure(
          value: double.infinity,
          fromUnitId: 'atm',
          toUnitId: 'pa',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertPressure(value: 1, fromUnitId: 'nope', toUnitId: 'pa'),
        throwsArgumentError,
      );
      expect(
        () => convertPressure(value: 1, fromUnitId: 'atm', toUnitId: 'nope'),
        throwsArgumentError,
      );
    });

    test('formats pressure values', () {
      expect(formatPressure(0), '0');
      expect(formatPressure(1), '1');
      expect(formatPressure(1.5), '1.5');
      expect(formatPressure(123.456789), '123.4568');
      expect(formatPressure(1e-5), '1e-5');
      expect(formatPressure(1 / 1e9), '1e-9');
      expect(formatPressure(1e12), '1e+12');
      expect(formatPressure(double.nan), '');
      expect(formatPressure(double.infinity), '');
    });
  });

  group('Secret Scanner', () {
    test('masks secret values for display', () {
      expect(maskSecretValue('abcdef'), '****');
      expect(maskSecretValue('12345678'), '****');
      expect(maskSecretValue('123456789'), '12*****89');
      expect(maskSecretValue('1234567890123456'), '1234********3456');
    });

    test('detects credential patterns with line and column positions', () {
      expect(scanForSecrets(''), isEmpty);
      expect(scanForSecrets('hello world'), isEmpty);
      expect(scanForSecrets("password = 'short'"), isEmpty);

      final aws = scanForSecrets('aws key AKIAIOSFODNN7EXAMPLE here');
      expect(aws.length, 1);
      expect(aws.single.type, 'AWS access key ID');
      expect(aws.single.line, 1);
      expect(aws.single.column, 9);
      expect(aws.single.value, 'AKIAIOSFODNN7EXAMPLE');
      expect(aws.single.masked, 'AKIA************MPLE');

      final generic = scanForSecrets('line one\npassword = "hunter22"\n');
      expect(generic.length, 1);
      expect(generic.single.type, 'Generic secret');
      expect(generic.single.line, 2);
      expect(generic.single.column, 13);
      expect(generic.single.value, 'hunter22');
      expect(generic.single.masked, '****');

      final githubToken = 'ghp_${List<String>.filled(36, 'a').join()}';
      final github = scanForSecrets('github: $githubToken');
      expect(github.length, 1);
      expect(github.single.type, 'GitHub token');
      expect(
        github.single.masked,
        'ghp_${List<String>.filled(32, '*').join()}aaaa',
      );

      final privateKey = scanForSecrets('-----BEGIN RSA PRIVATE KEY-----');
      expect(privateKey.single.type, 'Private key');

      final jwt =
          'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.signatureValue123';
      final bearerJwt = scanForSecrets('Authorization: Bearer $jwt');
      expect(bearerJwt.length, 1);
      expect(bearerJwt.single.type, 'JSON Web Token');

      final bearer = scanForSecrets(
        'Authorization: Bearer abcdefghijklmnopqrstuvwxyz',
      );
      expect(bearer.single.type, 'Bearer token');
      expect(bearer.single.value, 'abcdefghijklmnopqrstuvwxyz');

      final awsSecret = List<String>.filled(40, 'A').join();
      final awsSecretFindings = scanForSecrets(
        'aws_secret_access_key = "$awsSecret"',
      );
      expect(awsSecretFindings.length, 1);
      expect(awsSecretFindings.single.type, 'AWS secret access key');
      expect(awsSecretFindings.single.value, awsSecret);

      final db = scanForSecrets(
        'db = postgres://admin:s3cr3tpass@db.example.com/app',
      );
      expect(db.length, 1);
      expect(db.single.type, 'Database password');
      expect(db.single.value, 's3cr3tpass');
      expect(db.single.masked, 's3******ss');
    });

    test('detects provider tokens and formats reports', () {
      final fill = List<String>.filled;
      final samples = <List<String>>[
        ['xoxb-1234567890-abcdefghij', 'Slack token'],
        ['AIza${fill(35, 'A').join()}', 'Google API key'],
        ['sk_live_${fill(24, 'b').join()}', 'Stripe secret key'],
        ['sk-proj-${fill(20, 'c').join()}', 'API secret key (sk-)'],
        [
          'SG.${fill(22, 'a').join()}.${fill(43, 'b').join()}',
          'SendGrid API key',
        ],
        ['npm_${fill(36, 'd').join()}', 'npm token'],
        ['glpat-${fill(20, 'e').join()}', 'GitLab token'],
        ['github_pat_${fill(22, 'f').join()}', 'GitHub fine-grained token'],
      ];
      for (final sample in samples) {
        final findings = scanForSecrets('value: ${sample[0]}');
        expect(findings.length, 1, reason: sample[1]);
        expect(findings.single.type, sample[1]);
      }
      final aws = scanForSecrets('aws key AKIAIOSFODNN7EXAMPLE here').single;
      expect(
        formatSecretFindings([aws]),
        'AWS access key ID (line 1, column 9): AKIA************MPLE',
      );
      expect(formatSecretFindings(const []), 'No secrets detected.');
    });
  });

  group('Markdown Link Extractor', () {
    test('extracts inline, image, reference, definition, and autolinks', () {
      final input = [
        '# Links',
        '',
        'See [Example](https://example.com "Example Site") and '
            '![Logo](https://example.com/logo.png).',
        '',
        'A [reference link][docs] and [shortcut][].',
        '',
        '[docs]: https://docs.example.com "Docs"',
        '[shortcut]: https://shortcut.example.com',
        '',
        '<https://auto.example.com/path>',
        '',
        '`[code](https://code.example.com)`',
        '',
        '```md',
        '[fenced](https://fenced.example.com)',
        '```',
        '',
        'Duplicate [Example again](https://example.com).',
      ].join('\n');
      final links = extractMarkdownLinks(input);
      expect(links.map((link) => link.kind).toList(), [
        'inline-link',
        'image',
        'reference-link',
        'reference-link',
        'reference-definition',
        'reference-definition',
        'autolink',
        'inline-link',
      ]);
      expect(links.map((link) => link.url).toList(), [
        'https://example.com',
        'https://example.com/logo.png',
        'https://docs.example.com',
        'https://shortcut.example.com',
        'https://docs.example.com',
        'https://shortcut.example.com',
        'https://auto.example.com/path',
        'https://example.com',
      ]);
      expect(links[0].text, 'Example');
      expect(links[0].title, 'Example Site');
      expect(links[1].text, 'Logo');
      expect(links[2].text, 'reference link');
      expect(links[2].title, 'Docs');
      expect(links[3].text, 'shortcut');
      expect(links[4].text, 'docs');
      expect(links[4].title, 'Docs');
      expect(links[6].text, 'https://auto.example.com/path');

      final unique = extractMarkdownLinks(input, unique: true);
      expect(unique.map((link) => link.kind).toList(), [
        'inline-link',
        'image',
        'reference-link',
        'reference-link',
        'autolink',
      ]);
      expect(unique.map((link) => link.url).toList(), [
        'https://example.com',
        'https://example.com/logo.png',
        'https://docs.example.com',
        'https://shortcut.example.com',
        'https://auto.example.com/path',
      ]);
    });

    test('handles titles, angle URLs, images, and ignores unresolved refs', () {
      final angle = extractMarkdownLinks(
        "[Angle](<https://angle.example.com/a> 'Single')",
      );
      expect(angle.single.url, 'https://angle.example.com/a');
      expect(angle.single.title, 'Single');

      final paren = extractMarkdownLinks(
        '[Paren](https://p.example.com (Paren Title))',
      );
      expect(paren.single.url, 'https://p.example.com');
      expect(paren.single.title, 'Paren Title');

      final imageRef = extractMarkdownLinks(
        '![Alt text][pic]\n\n[pic]: https://img.example.com/p.png',
      );
      expect(imageRef.length, 2);
      expect(imageRef.first.kind, 'image');
      expect(imageRef.first.text, 'Alt text');
      expect(imageRef.first.url, 'https://img.example.com/p.png');
      expect(imageRef.last.kind, 'reference-definition');

      expect(extractMarkdownLinks('[text][missing]'), isEmpty);
      expect(extractMarkdownLinks('[docs]'), isEmpty);
      expect(extractMarkdownLinks(''), isEmpty);
      expect(extractMarkdownLinks('plain text'), isEmpty);
      final code = extractMarkdownLinks(
        '`[x](https://x.com)` <https://yes.com>',
      );
      expect(code.length, 1);
      expect(code.single.kind, 'autolink');
      expect(code.single.url, 'https://yes.com');
    });
  });

  group('Crockford Base32', () {
    test('encodes bytes and supports optional padding', () {
      expect(crockfordBase32Encode(const []), '');
      expect(crockfordBase32Encode(const [], pad: true), '');
      expect(crockfordBase32Encode(const [0]), '00');
      expect(crockfordBase32Encode(const [255]), 'ZW');
      expect(crockfordBase32Encode(const [72, 105]), '91MG');
      expect(crockfordBase32Encode(utf8.encode('hello')), 'D1JPRV3F');
      expect(crockfordBase32Encode(const [0, 1, 2, 3]), '000G40R');
      expect(crockfordBase32Encode(const [72, 105], pad: true), '91MG====');
      expect(crockfordBase32Encode(const [0, 1, 2, 3], pad: true), '000G40R=');
    });

    test('decodes aliases, separators, and rejects invalid input', () {
      expect(crockfordBase32Decode('ZW'), [255]);
      expect(crockfordBase32Decode('zw'), [255]);
      expect(crockfordBase32Decode('Z-W'), [255]);
      expect(crockfordBase32Decode(' Z W '), [255]);
      expect(crockfordBase32Decode('ZW======'), [255]);
      expect(crockfordBase32Decode('OG'), [4]);
      expect(crockfordBase32Decode('IG'), [12]);
      expect(crockfordBase32Decode('LG'), [12]);
      expect(crockfordBase32Decode('lg'), [12]);
      expect(crockfordBase32Decode(''), isEmpty);
      expect(crockfordBase32Decode('   '), isEmpty);
      expect(crockfordBase32Decode('---'), isEmpty);
      final encoded = crockfordBase32Encode(utf8.encode('Hello, Dexor!'));
      expect(utf8.decode(crockfordBase32Decode(encoded)), 'Hello, Dexor!');
      expect(
        utf8.decode(
          crockfordBase32Decode(crockfordBase32Encode(utf8.encode('DEXOR'))),
        ),
        'DEXOR',
      );
      expect(() => crockfordBase32Decode('U'), throwsFormatException);
      expect(() => crockfordBase32Decode('u'), throwsFormatException);
      expect(() => crockfordBase32Decode('!'), throwsFormatException);
      expect(() => crockfordBase32Decode('01'), throwsFormatException);
    });
  });

  group('EditorConfig Generator', () {
    test('builds root, global options, and overrides', () {
      expect(
        buildEditorConfig(const EditorConfigOptions()),
        'root = true\n\n'
        '[*]\n'
        'indent_style = space\n'
        'indent_size = 2\n'
        'end_of_line = lf\n'
        'charset = utf-8\n'
        'trim_trailing_whitespace = true\n'
        'insert_final_newline = true',
      );
      expect(
        buildEditorConfig(
          const EditorConfigOptions(
            maxLineLength: 100,
            overrides: {
              '*.md': {'trim_trailing_whitespace': 'false'},
            },
          ),
        ),
        'root = true\n\n'
        '[*]\n'
        'indent_style = space\n'
        'indent_size = 2\n'
        'end_of_line = lf\n'
        'charset = utf-8\n'
        'trim_trailing_whitespace = true\n'
        'insert_final_newline = true\n'
        'max_line_length = 100\n\n'
        '[*.md]\n'
        'trim_trailing_whitespace = false',
      );
      expect(
        buildEditorConfig(
          const EditorConfigOptions(
            root: false,
            indentStyle: 'tab',
            indentSize: 4,
            endOfLine: 'crlf',
            charset: 'utf-16le',
            trimTrailingWhitespace: false,
            insertFinalNewline: false,
            maxLineLength: 80,
            overrides: {
              '*.md': {'trim_trailing_whitespace': 'false'},
              'Makefile': {'indent_style': 'tab'},
            },
          ),
        ),
        '[*]\n'
        'indent_style = tab\n'
        'indent_size = 4\n'
        'end_of_line = crlf\n'
        'charset = utf-16le\n'
        'trim_trailing_whitespace = false\n'
        'insert_final_newline = false\n'
        'max_line_length = 80\n\n'
        '[*.md]\n'
        'trim_trailing_whitespace = false\n\n'
        '[Makefile]\n'
        'indent_style = tab',
      );
      expect(
        buildEditorConfig(
          const EditorConfigOptions(
            overrides: {
              ' *.md ': {' indent_size ': ' 4 '},
              '*.txt': {},
            },
          ),
        ),
        'root = true\n\n'
        '[*]\n'
        'indent_style = space\n'
        'indent_size = 2\n'
        'end_of_line = lf\n'
        'charset = utf-8\n'
        'trim_trailing_whitespace = true\n'
        'insert_final_newline = true\n\n'
        '[*.md]\n'
        'indent_size = 4',
      );
    });

    test('validates options and override sections', () {
      expect(
        () => buildEditorConfig(const EditorConfigOptions(indentStyle: 'tabs')),
        throwsArgumentError,
      );
      expect(
        () => buildEditorConfig(const EditorConfigOptions(indentSize: 0)),
        throwsArgumentError,
      );
      expect(
        () => buildEditorConfig(const EditorConfigOptions(indentSize: 17)),
        throwsArgumentError,
      );
      expect(
        () => buildEditorConfig(const EditorConfigOptions(endOfLine: 'lfcr')),
        throwsArgumentError,
      );
      expect(
        () => buildEditorConfig(const EditorConfigOptions(charset: 'ascii')),
        throwsArgumentError,
      );
      expect(
        () => buildEditorConfig(const EditorConfigOptions(maxLineLength: 0)),
        throwsArgumentError,
      );
      expect(
        () => buildEditorConfig(
          const EditorConfigOptions(
            overrides: {
              '': {'indent_size': '2'},
            },
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildEditorConfig(
          const EditorConfigOptions(
            overrides: {
              '[bad]': {'indent_size': '2'},
            },
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildEditorConfig(
          const EditorConfigOptions(
            overrides: {
              '*.md': {'Bad Key': 'x'},
            },
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildEditorConfig(
          const EditorConfigOptions(
            overrides: {
              '*.md': {'indent_size': ' '},
            },
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildEditorConfig(
          const EditorConfigOptions(
            overrides: {
              '*.md': {'indent_size': '2\n3'},
            },
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('Image Channel Extractor', () {
    test('extracts red, green, blue, and alpha channels', () {
      final source = img.Image(width: 2, height: 1, numChannels: 4);
      source.setPixelRgba(0, 0, 10, 20, 30, 40);
      source.setPixelRgba(1, 0, 200, 100, 50, 255);

      final red = ImageChannelExtractor.extract(source);
      expect(red.getPixel(0, 0).r, 10);
      expect(red.getPixel(0, 0).g, 10);
      expect(red.getPixel(0, 0).b, 10);
      expect(red.getPixel(0, 0).a, 40);
      expect(red.getPixel(1, 0).r, 200);

      final green = ImageChannelExtractor.extract(source, channel: 'green');
      expect(green.getPixel(0, 0).r, 20);
      expect(green.getPixel(1, 0).g, 100);

      final blue = ImageChannelExtractor.extract(source, channel: 'blue');
      expect(blue.getPixel(0, 0).b, 30);
      expect(blue.getPixel(1, 0).r, 50);
      expect(blue.getPixel(1, 0).a, 255);

      final alpha = ImageChannelExtractor.extract(source, channel: 'alpha');
      expect(alpha.getPixel(0, 0).r, 40);
      expect(alpha.getPixel(0, 0).g, 40);
      expect(alpha.getPixel(0, 0).b, 40);
      expect(alpha.getPixel(0, 0).a, 255);
      expect(alpha.getPixel(1, 0).r, 255);
      expect(alpha.getPixel(1, 0).a, 255);
      expect(source.getPixel(0, 0).g, 20);

      expect(
        () => ImageChannelExtractor.extract(source, channel: 'luma'),
        throwsArgumentError,
      );
    });

    test('encodes channel outputs and validates options', () {
      final source = img.Image(width: 2, height: 2, numChannels: 4);
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 2; x++) {
          source.setPixelRgba(x, y, 10, 20, 30, 40);
        }
      }
      final png = Uint8List.fromList(img.encodePng(source));
      final redPng = img.decodePng(
        ImageChannelExtractor.applyBytes(png, channel: 'red'),
      );
      expect(redPng, isNotNull);
      expect(redPng!.getPixel(0, 0).r, 10);
      expect(redPng.getPixel(0, 0).g, 10);
      expect(redPng.getPixel(0, 0).a, 40);
      final alphaPng = img.decodePng(
        ImageChannelExtractor.applyBytes(png, channel: 'alpha'),
      );
      expect(alphaPng!.getPixel(0, 0).r, 40);
      expect(alphaPng.getPixel(0, 0).a, 255);
      final jpg = ImageChannelExtractor.applyBytes(
        png,
        channel: 'green',
        outputFormat: 'jpeg',
        jpegQuality: 80,
      );
      expect(img.decodeJpg(jpg), isNotNull);
      expect(
        () => ImageChannelExtractor.applyBytes(png, channel: 'luma'),
        throwsArgumentError,
      );
      expect(
        () => ImageChannelExtractor.applyBytes(png, outputFormat: 'gif'),
        throwsArgumentError,
      );
      expect(
        () => ImageChannelExtractor.applyBytes(png, jpegQuality: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageChannelExtractor.applyBytes(png, jpegQuality: 101),
        throwsArgumentError,
      );
      expect(
        () => ImageChannelExtractor.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('.htaccess Redirect Generator', () {
    test('builds HTTPS, host canonicalization, and redirect rules', () {
      expect(
        buildHtaccessRedirects(const HtaccessOptions()),
        'RewriteEngine On\n'
        'RewriteCond %{HTTPS} off\n'
        'RewriteRule ^ https://%{HTTP_HOST}%{REQUEST_URI} [L,R=301]',
      );
      expect(
        buildHtaccessRedirects(
          const HtaccessOptions(forceHttps: false, hostMode: 'www'),
        ),
        'RewriteEngine On\n'
        r'RewriteCond %{HTTP_HOST} !^www\. [NC]'
        '\n'
        r'RewriteRule ^ https://www.%{HTTP_HOST}%{REQUEST_URI} [L,R=301]',
      );
      expect(
        buildHtaccessRedirects(const HtaccessOptions(hostMode: 'non-www')),
        'RewriteEngine On\n'
        'RewriteCond %{HTTPS} off\n'
        'RewriteRule ^ https://%{HTTP_HOST}%{REQUEST_URI} [L,R=301]\n\n'
        r'RewriteCond %{HTTP_HOST} ^www\.(.+)$ [NC]'
        '\n'
        'RewriteRule ^ https://%1%{REQUEST_URI} [L,R=301]',
      );
      expect(
        buildHtaccessRedirects(
          const HtaccessOptions(
            forceHttps: false,
            redirects: [
              HtaccessRedirect(
                source: ' /old ',
                target: ' https://example.com/new ',
              ),
              HtaccessRedirect(
                source: '/temp',
                target: '/new',
                statusCode: 302,
              ),
              HtaccessRedirect(source: '/perm', target: '/x', statusCode: 308),
            ],
          ),
        ),
        'Redirect 301 /old https://example.com/new\n'
        'Redirect 302 /temp /new\n'
        'Redirect 308 /perm /x',
      );
      expect(
        buildHtaccessRedirects(
          const HtaccessOptions(
            redirects: [HtaccessRedirect(source: '/old', target: '/new')],
          ),
        ),
        'RewriteEngine On\n'
        'RewriteCond %{HTTPS} off\n'
        'RewriteRule ^ https://%{HTTP_HOST}%{REQUEST_URI} [L,R=301]\n\n'
        'Redirect 301 /old /new',
      );
      expect(
        buildHtaccessRedirects(
          const HtaccessOptions(forceHttps: false, hostMode: 'none'),
        ),
        '',
      );
      expect(
        () => buildHtaccessRedirects(const HtaccessOptions(hostMode: 'bad')),
        throwsArgumentError,
      );
      expect(
        () => buildHtaccessRedirects(
          const HtaccessOptions(
            redirects: [HtaccessRedirect(source: 'old', target: '/new')],
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildHtaccessRedirects(
          const HtaccessOptions(
            redirects: [HtaccessRedirect(source: '/bad path', target: '/new')],
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildHtaccessRedirects(
          const HtaccessOptions(
            redirects: [HtaccessRedirect(source: '', target: '/new')],
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildHtaccessRedirects(
          const HtaccessOptions(
            redirects: [HtaccessRedirect(source: '/old', target: 'ftp://x')],
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildHtaccessRedirects(
          const HtaccessOptions(
            redirects: [HtaccessRedirect(source: '/old', target: '')],
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildHtaccessRedirects(
          const HtaccessOptions(
            redirects: [
              HtaccessRedirect(source: '/old', target: '/new', statusCode: 200),
            ],
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('Tap Code', () {
    test('encodes and decodes tap coordinates', () {
      expect(tapCodeEncode('HELLO WORLD'), '23 15 31 31 34 / 52 34 42 31 14');
      expect(tapCodeDecode('23 15 31 31 34 / 52 34 42 31 14'), 'HELLO WORLD');
      expect(
        tapCodeEncode('  hello   world  '),
        '23 15 31 31 34 / 52 34 42 31 14',
      );
      expect(tapCodeEncode('K'), '13');
      expect(tapCodeDecode('13'), 'C');
      expect(tapCodeEncode('A'), '11');
      expect(tapCodeDecode('11'), 'A');
      expect(tapCodeEncode('J'), '25');
      expect(tapCodeDecode('25'), 'J');
      expect(tapCodeEncode('Z'), '55');
      expect(tapCodeDecode('55'), 'Z');
      expect(tapCodeEncode('  '), '');
      expect(tapCodeDecode('  '), '');
      expect(tapCodeDecode('23,15 31-31.34 | 52 34 42 31 14'), 'HELLO WORLD');
      expect(tapCodeDecode('23/15'), 'H E');
    });

    test('rejects unsupported characters and invalid coordinates', () {
      expect(() => tapCodeEncode('HELLO!'), throwsFormatException);
      expect(() => tapCodeEncode('123'), throwsFormatException);
      expect(() => tapCodeDecode('06'), throwsFormatException);
      expect(() => tapCodeDecode('16'), throwsFormatException);
      expect(() => tapCodeDecode('2'), throwsFormatException);
      expect(() => tapCodeDecode('23 1'), throwsFormatException);
      expect(() => tapCodeDecode('abc'), throwsFormatException);
    });
  });

  group('Energy Converter', () {
    test('converts SI, thermal, electrical, and atomic energy units', () {
      expect(energyConversionUnits.length, 10);
      expect(
        convertEnergy(value: 1, fromUnitId: 'kj', toUnitId: 'j'),
        closeTo(1000, 1e-9),
      );
      expect(
        convertEnergy(value: 1, fromUnitId: 'kcal', toUnitId: 'cal'),
        closeTo(1000, 1e-9),
      );
      expect(
        convertEnergy(value: 1, fromUnitId: 'wh', toUnitId: 'j'),
        closeTo(3600, 1e-9),
      );
      expect(
        convertEnergy(value: 1, fromUnitId: 'kwh', toUnitId: 'j'),
        closeTo(3600000, 1e-6),
      );
      expect(
        convertEnergy(value: 1, fromUnitId: 'kwh', toUnitId: 'wh'),
        closeTo(1000, 1e-9),
      );
      expect(
        convertEnergy(value: 1, fromUnitId: 'kwh', toUnitId: 'mj'),
        closeTo(3.6, 1e-9),
      );
      expect(
        convertEnergy(value: 1, fromUnitId: 'cal', toUnitId: 'j'),
        closeTo(4.184, 1e-9),
      );
      expect(
        convertEnergy(value: 1, fromUnitId: 'btu', toUnitId: 'j'),
        closeTo(1055.05585262, 1e-9),
      );
      expect(
        convertEnergy(value: 1, fromUnitId: 'ev', toUnitId: 'j'),
        closeTo(1.602176634e-19, 1e-29),
      );
      expect(
        convertEnergy(value: 1, fromUnitId: 'ftlb', toUnitId: 'j'),
        closeTo(1.3558179483314004, 1e-12),
      );
      expect(
        convertEnergy(value: 1, fromUnitId: 'j', toUnitId: 'ev'),
        closeTo(6.241509074e18, 1e10),
      );
      expect(convertEnergy(value: 0, fromUnitId: 'kwh', toUnitId: 'j'), 0);
      expect(
        () => convertEnergy(value: -1, fromUnitId: 'kwh', toUnitId: 'j'),
        throwsArgumentError,
      );
      expect(
        () =>
            convertEnergy(value: double.nan, fromUnitId: 'kwh', toUnitId: 'j'),
        throwsArgumentError,
      );
      expect(
        () => convertEnergy(
          value: double.infinity,
          fromUnitId: 'kwh',
          toUnitId: 'j',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertEnergy(value: 1, fromUnitId: 'nope', toUnitId: 'j'),
        throwsArgumentError,
      );
      expect(
        () => convertEnergy(value: 1, fromUnitId: 'kwh', toUnitId: 'nope'),
        throwsArgumentError,
      );
    });

    test('formats energy values', () {
      expect(formatEnergy(0), '0');
      expect(formatEnergy(1), '1');
      expect(formatEnergy(1.5), '1.5');
      expect(formatEnergy(123.456789), '123.4568');
      expect(formatEnergy(1e-5), '1e-5');
      expect(formatEnergy(1 / 1e9), '1e-9');
      expect(formatEnergy(1e12), '1e+12');
      expect(formatEnergy(double.nan), '');
      expect(formatEnergy(double.infinity), '');
    });
  });

  group('Image Histogram Equalizer', () {
    test(
      'equalizes channels with strength blending and alpha preservation',
      () {
        final source = img.Image(width: 4, height: 1, numChannels: 4);
        final values = [0, 64, 128, 255];
        for (var x = 0; x < 4; x++) {
          source.setPixelRgba(x, 0, values[x], values[x], values[x], 10 + x);
        }
        final equalized = ImageHistogramEqualizer.apply(source);
        expect(
          [for (var x = 0; x < 4; x++) equalized.getPixel(x, 0).r],
          [0, 85, 170, 255],
        );
        expect(
          [for (var x = 0; x < 4; x++) equalized.getPixel(x, 0).a],
          [10, 11, 12, 13],
        );

        final half = ImageHistogramEqualizer.apply(source, strength: 0.5);
        expect(
          [for (var x = 0; x < 4; x++) half.getPixel(x, 0).r],
          [0, 75, 149, 255],
        );
        final dry = ImageHistogramEqualizer.apply(source, strength: 0);
        expect(
          [for (var x = 0; x < 4; x++) dry.getPixel(x, 0).r],
          [0, 64, 128, 255],
        );
        expect(source.getPixel(1, 0).r, 64);

        final constant = img.Image(width: 2, height: 2, numChannels: 4);
        for (var y = 0; y < 2; y++) {
          for (var x = 0; x < 2; x++) {
            constant.setPixelRgba(x, y, 128, 128, 128, 200);
          }
        }
        final constantOut = ImageHistogramEqualizer.apply(constant);
        expect(constantOut.getPixel(0, 0).r, 128);
        expect(constantOut.getPixel(0, 0).a, 200);

        final mixed = img.Image(width: 2, height: 1, numChannels: 4);
        mixed.setPixelRgba(0, 0, 0, 10, 50, 80);
        mixed.setPixelRgba(1, 0, 255, 10, 150, 200);
        final mixedOut = ImageHistogramEqualizer.apply(mixed);
        expect(mixedOut.getPixel(0, 0).r, 0);
        expect(mixedOut.getPixel(1, 0).r, 255);
        expect(mixedOut.getPixel(0, 0).g, 10);
        expect(mixedOut.getPixel(1, 0).g, 10);
        expect(mixedOut.getPixel(0, 0).b, 0);
        expect(mixedOut.getPixel(1, 0).b, 255);
        expect(mixedOut.getPixel(0, 0).a, 80);
        expect(mixedOut.getPixel(1, 0).a, 200);
      },
    );

    test('encodes equalized images and validates options', () {
      final source = img.Image(width: 4, height: 1, numChannels: 4);
      final values = [0, 64, 128, 255];
      for (var x = 0; x < 4; x++) {
        source.setPixelRgba(x, 0, values[x], values[x], values[x], 255);
      }
      final png = Uint8List.fromList(img.encodePng(source));
      final equalizedPng = img.decodePng(
        ImageHistogramEqualizer.applyBytes(png),
      );
      expect(equalizedPng, isNotNull);
      expect(equalizedPng!.getPixel(1, 0).r, 85);
      final jpg = ImageHistogramEqualizer.applyBytes(
        png,
        outputFormat: 'jpeg',
        jpegQuality: 80,
      );
      expect(img.decodeJpg(jpg), isNotNull);
      expect(
        () => ImageHistogramEqualizer.apply(source, strength: -0.1),
        throwsArgumentError,
      );
      expect(
        () => ImageHistogramEqualizer.apply(source, strength: 1.1),
        throwsArgumentError,
      );
      expect(
        () => ImageHistogramEqualizer.apply(source, strength: double.nan),
        throwsArgumentError,
      );
      expect(
        () => ImageHistogramEqualizer.applyBytes(png, outputFormat: 'gif'),
        throwsArgumentError,
      );
      expect(
        () => ImageHistogramEqualizer.applyBytes(png, jpegQuality: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageHistogramEqualizer.applyBytes(png, jpegQuality: 101),
        throwsArgumentError,
      );
      expect(
        () => ImageHistogramEqualizer.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('CSS Flexbox Generator', () {
    test('generates flexbox container CSS', () {
      expect(flexDirections.length, 4);
      expect(flexJustifyValues.length, 6);
      expect(flexAlignValues.length, 5);
      expect(flexWrapValues.length, 3);
      expect(
        buildFlexboxCss(const FlexboxOptions()),
        '.flex-container {\n'
        '  display: flex;\n'
        '  flex-direction: row;\n'
        '  justify-content: center;\n'
        '  align-items: center;\n'
        '  flex-wrap: wrap;\n'
        '  gap: 16px;\n'
        '}',
      );
      expect(
        buildFlexboxCss(
          const FlexboxOptions(
            direction: 'column-reverse',
            justifyContent: 'space-between',
            alignItems: 'stretch',
            wrap: 'nowrap',
            gap: 0,
          ),
        ),
        '.flex-container {\n'
        '  display: flex;\n'
        '  flex-direction: column-reverse;\n'
        '  justify-content: space-between;\n'
        '  align-items: stretch;\n'
        '  flex-wrap: nowrap;\n'
        '  gap: 0px;\n'
        '}',
      );
      expect(
        buildFlexboxCss(const FlexboxOptions(gap: 12.5)),
        contains('gap: 12.5px;'),
      );
      expect(
        buildFlexboxCss(const FlexboxOptions(gap: 512)),
        contains('gap: 512px;'),
      );
      expect(
        () => buildFlexboxCss(const FlexboxOptions(direction: 'diagonal')),
        throwsArgumentError,
      );
      expect(
        () => buildFlexboxCss(const FlexboxOptions(justifyContent: 'start')),
        throwsArgumentError,
      );
      expect(
        () => buildFlexboxCss(const FlexboxOptions(alignItems: 'middle')),
        throwsArgumentError,
      );
      expect(
        () => buildFlexboxCss(const FlexboxOptions(wrap: 'wrap-all')),
        throwsArgumentError,
      );
      expect(
        () => buildFlexboxCss(const FlexboxOptions(gap: -1)),
        throwsArgumentError,
      );
      expect(
        () => buildFlexboxCss(const FlexboxOptions(gap: 513)),
        throwsArgumentError,
      );
      expect(
        () => buildFlexboxCss(const FlexboxOptions(gap: double.nan)),
        throwsArgumentError,
      );
      expect(
        () => buildFlexboxCss(const FlexboxOptions(gap: double.infinity)),
        throwsArgumentError,
      );
    });
  });

  group('URL Safety Analyzer', () {
    test('assesses URL risk indicators and scores', () {
      final clean = analyzeUrlSafety('https://example.com/path');
      expect(clean.host, 'example.com');
      expect(clean.findings, isEmpty);
      expect(clean.score, 0);
      expect(clean.riskLevel, 'Low');
      final wwwClean = analyzeUrlSafety('https://www.example.com');
      expect(wwwClean.findings, isEmpty);

      final http = analyzeUrlSafety('http://example.com');
      expect(http.findings.map((finding) => finding.title).toList(), [
        'Uses plain HTTP',
      ]);
      expect(http.score, 2);
      expect(http.riskLevel, 'Moderate');
      expect(
        formatUrlSafetyReport(http),
        'Risk: Moderate (score 2)\n'
        'Host: example.com\n'
        '- [MEDIUM] Uses plain HTTP: Traffic is unencrypted; prefer HTTPS.',
      );

      final critical = analyzeUrlSafety(
        'http://user:pass@192.168.1.10/account',
      );
      expect(critical.findings.map((finding) => finding.title).toList(), [
        'Credentials in URL',
        'Uses plain HTTP',
        'IP address host',
      ]);
      expect(critical.score, 8);
      expect(critical.riskLevel, 'Critical');

      final shortener = analyzeUrlSafety('https://bit.ly/abc');
      expect(shortener.findings.single.title, 'URL shortener');
      expect(shortener.riskLevel, 'Moderate');
      final punycode = analyzeUrlSafety('https://xn--paypal-xyz.com');
      expect(punycode.findings.single.title, 'Punycode host');
      final badTld = analyzeUrlSafety('https://example.zip/file');
      expect(badTld.findings.single.title, 'Suspicious TLD');
      final port = analyzeUrlSafety('https://example.com:8080');
      expect(port.findings.single.title, 'Non-standard port');
      expect(port.findings.single.detail, contains('8080'));
      final executable = analyzeUrlSafety(
        'https://example.com/download/setup.exe',
      );
      expect(executable.findings.single.title, 'Executable download link');
      expect(executable.score, 3);
      expect(executable.riskLevel, 'High');

      final suspiciousHost = analyzeUrlSafety(
        'https://login.verify.account.example.com/update',
      );
      expect(suspiciousHost.findings.map((finding) => finding.title).toList(), [
        'Excessive subdomains',
        'Suspicious host keywords',
      ]);
      expect(
        suspiciousHost.findings.last.detail,
        'Host contains: login, verify, account.',
      );
      expect(suspiciousHost.score, 4);
      expect(suspiciousHost.riskLevel, 'High');

      final longUrl =
          'https://example.com/${List<String>.filled(110, 'a').join()}';
      final longReport = analyzeUrlSafety(longUrl);
      expect(longReport.findings.single.title, 'Long URL');
      expect(longReport.findings.single.detail, 'URL is 130 characters long.');
      expect(longReport.riskLevel, 'Moderate');

      expect(
        formatUrlSafetyReport(clean),
        contains('No suspicious indicators found.'),
      );
    });

    test('rejects malformed URLs', () {
      for (final value in [
        '',
        '   ',
        'example.com',
        'ftp://example.com',
        'https://',
        'http://?x=1',
        'https://exa mple.com',
        'mailto:user@example.com',
      ]) {
        expect(
          () => analyzeUrlSafety(value),
          throwsFormatException,
          reason: value,
        );
      }
    });
  });

  group('Zodiac Sign Calculator', () {
    test('maps cusp boundaries and leap days to zodiac signs', () {
      expect(zodiacSigns.length, 12);
      expect(zodiacSigns.map((sign) => sign.name).toList(), [
        'Aries',
        'Taurus',
        'Gemini',
        'Cancer',
        'Leo',
        'Virgo',
        'Libra',
        'Scorpio',
        'Sagittarius',
        'Capricorn',
        'Aquarius',
        'Pisces',
      ]);
      final cases = <List<Object>>[
        [DateTime(2024, 3, 20), 'Pisces'],
        [DateTime(2024, 3, 21), 'Aries'],
        [DateTime(2024, 4, 19), 'Aries'],
        [DateTime(2024, 4, 20), 'Taurus'],
        [DateTime(2024, 5, 20), 'Taurus'],
        [DateTime(2024, 5, 21), 'Gemini'],
        [DateTime(2024, 6, 20), 'Gemini'],
        [DateTime(2024, 6, 21), 'Cancer'],
        [DateTime(2024, 7, 22), 'Cancer'],
        [DateTime(2024, 7, 23), 'Leo'],
        [DateTime(2024, 8, 22), 'Leo'],
        [DateTime(2024, 8, 23), 'Virgo'],
        [DateTime(2024, 9, 22), 'Virgo'],
        [DateTime(2024, 9, 23), 'Libra'],
        [DateTime(2024, 10, 22), 'Libra'],
        [DateTime(2024, 10, 23), 'Scorpio'],
        [DateTime(2024, 11, 21), 'Scorpio'],
        [DateTime(2024, 11, 22), 'Sagittarius'],
        [DateTime(2024, 12, 21), 'Sagittarius'],
        [DateTime(2024, 12, 22), 'Capricorn'],
        [DateTime(2024, 1, 19), 'Capricorn'],
        [DateTime(2024, 1, 20), 'Aquarius'],
        [DateTime(2024, 2, 18), 'Aquarius'],
        [DateTime(2024, 2, 19), 'Pisces'],
        [DateTime(2024, 2, 29), 'Pisces'],
      ];
      for (final entry in cases) {
        expect(
          zodiacSignForDate(entry[0] as DateTime).name,
          entry[1],
          reason: '${entry[0]}',
        );
      }
      final aries = zodiacSignForDate(DateTime(2024, 3, 21, 23, 59));
      expect(aries.element, 'Fire');
      expect(aries.modality, 'Cardinal');
      expect(aries.rulingPlanet, 'Mars');
      expect(aries.dateRange, 'Mar 21 – Apr 19');
      final leo = zodiacSignForDate(DateTime(2000, 8, 1));
      expect(leo.element, 'Fire');
      expect(leo.modality, 'Fixed');
      expect(leo.rulingPlanet, 'Sun');
      final pisces = zodiacSignForDate(DateTime(2000, 3, 1));
      expect(pisces.element, 'Water');
      expect(pisces.modality, 'Mutable');
      expect(pisces.rulingPlanet, 'Neptune');
    });
  });

  group('CSS Text Shadow Generator', () {
    test('builds text-shadow CSS with formatting and validation', () {
      expect(
        buildTextShadowCss(const TextShadowSpec()),
        '0px 2px 4px rgba(0, 0, 0, 0.35)',
      );
      expect(
        buildTextShadowCss(
          const TextShadowSpec(
            offsetX: 3,
            offsetY: -2,
            blurRadius: 8.5,
            color: ' #000 ',
          ),
        ),
        '3px -2px 8.5px #000',
      );
      expect(
        buildTextShadowCss(
          const TextShadowSpec(
            offsetX: -0.0,
            offsetY: 1.234,
            blurRadius: 0,
            color: '#fff',
          ),
        ),
        '0px 1.23px 0px #fff',
      );
      expect(
        () => buildTextShadowCss(const TextShadowSpec(blurRadius: -1)),
        throwsArgumentError,
      );
      expect(
        () => buildTextShadowCss(const TextShadowSpec(offsetX: double.nan)),
        throwsArgumentError,
      );
      expect(
        () =>
            buildTextShadowCss(const TextShadowSpec(offsetY: double.infinity)),
        throwsArgumentError,
      );
      expect(
        () => buildTextShadowCss(const TextShadowSpec(color: '   ')),
        throwsArgumentError,
      );
    });
  });

  group('Subtitle Time Shifter', () {
    test('shifts SRT and WebVTT timings with clamping and dropping', () {
      final srt = [
        '1',
        '00:00:01,000 --> 00:00:03,000',
        'First cue',
        '',
        '2',
        '00:00:05,000 --> 00:00:06,500',
        'Second cue',
      ].join('\n');
      expect(
        shiftSubtitleTimings(srt, 1.5),
        '1\n'
        '00:00:02,500 --> 00:00:04,500\n'
        'First cue\n\n'
        '2\n'
        '00:00:06,500 --> 00:00:08,000\n'
        'Second cue',
      );
      expect(
        shiftSubtitleTimings(srt, 0.25),
        contains('00:00:01,250 --> 00:00:03,250'),
      );
      expect(
        shiftSubtitleTimings(srt.replaceAll('\n', '\r\n'), 1.5),
        contains('00:00:02,500 --> 00:00:04,500'),
      );
      expect(shiftSubtitleTimings(srt, 0), srt);

      final early = [
        '1',
        '00:00:00,000 --> 00:00:01,000',
        'Dropped',
        '',
        '2',
        '00:00:01,500 --> 00:00:02,500',
        'Kept',
      ].join('\n');
      expect(
        shiftSubtitleTimings(early, -2),
        '1\n'
        '00:00:00,000 --> 00:00:00,500\n'
        'Kept',
      );

      final vtt = [
        'WEBVTT',
        '',
        '00:00:01.000 --> 00:00:02.000',
        'Line one',
        '',
        '00:00:04.000 --> 00:00:05.500',
        'Line two',
      ].join('\n');
      expect(
        shiftSubtitleTimings(vtt, 1),
        'WEBVTT\n\n'
        '00:00:02.000 --> 00:00:03.000\n'
        'Line one\n\n'
        '00:00:05.000 --> 00:00:06.500\n'
        'Line two',
      );
      expect(
        shiftSubtitleTimings('WEBVTT\n\n00:00:00.500 --> 00:00:01.500\nHi', -1),
        'WEBVTT\n\n00:00:00.000 --> 00:00:00.500\nHi',
      );
      expect(shiftSubtitleTimings('', 2), '');
      expect(shiftSubtitleTimings('   ', 2), '');
      expect(shiftSubtitleTimings('WEBVTT', 2), '');
      expect(() => shiftSubtitleTimings(srt, double.nan), throwsArgumentError);
      expect(
        () => shiftSubtitleTimings(srt, double.infinity),
        throwsArgumentError,
      );
      expect(
        () => shiftSubtitleTimings('not a subtitle', 1),
        throwsFormatException,
      );
      expect(
        () => shiftSubtitleTimings('1\n00:00:05,000 --> 00:00:04,000\ntext', 1),
        throwsFormatException,
      );
    });
  });

  group('IEEE 754 Converter', () {
    test('encodes single and double precision values', () {
      final singleOne = ieee754Encode(1.0);
      expect(singleOne.hex, '3F800000');
      expect(singleOne.binary, '00111111100000000000000000000000');
      expect(singleOne.signBit, '0');
      expect(singleOne.exponentBits, '01111111');
      expect(singleOne.mantissaBits, List<String>.filled(23, '0').join());
      expect(singleOne.binary.length, 32);
      expect(ieee754Encode(1.5).hex, '3FC00000');
      expect(ieee754Encode(-2.5).hex, 'C0200000');
      expect(ieee754Encode(0.0).hex, '00000000');
      expect(ieee754Encode(0.1).hex, '3DCCCCCD');
      expect(ieee754Encode(double.infinity).hex, '7F800000');
      expect(ieee754Encode(double.negativeInfinity).hex, 'FF800000');

      final doubleOne = ieee754Encode(1.0, doublePrecision: true);
      expect(doubleOne.hex, '3FF0000000000000');
      expect(doubleOne.binary.length, 64);
      expect(doubleOne.signBit, '0');
      expect(doubleOne.exponentBits, '01111111111');
      expect(doubleOne.mantissaBits, List<String>.filled(52, '0').join());
      expect(
        ieee754Encode(-2.5, doublePrecision: true).hex,
        'C004000000000000',
      );
      expect(ieee754Encode(0.1, doublePrecision: true).hex, '3FB999999999999A');
    });

    test('decodes hex and binary and rejects invalid input', () {
      expect(ieee754DecodeHex('3F800000'), 1.0);
      expect(ieee754DecodeHex('c0200000'), -2.5);
      expect(ieee754DecodeHex('0x3fc00000'), 1.5);
      expect(ieee754DecodeHex('3F C0 00 00'), 1.5);
      expect(ieee754DecodeHex('3DCCCCCD'), closeTo(0.1, 1e-7));
      expect(ieee754DecodeHex('3FF0000000000000', doublePrecision: true), 1.0);
      expect(
        ieee754DecodeHex('3FB999999999999A', doublePrecision: true),
        closeTo(0.1, 1e-16),
      );
      expect(ieee754DecodeBinary('00111111100000000000000000000000'), 1.0);
      final negative = ieee754Encode(-2.5);
      expect(ieee754DecodeBinary(negative.binary), -2.5);
      final doubleValue = ieee754Encode(1.5, doublePrecision: true);
      expect(
        ieee754DecodeBinary(doubleValue.binary, doublePrecision: true),
        1.5,
      );

      expect(() => ieee754DecodeHex(''), throwsFormatException);
      expect(() => ieee754DecodeHex('3F80'), throwsFormatException);
      expect(() => ieee754DecodeHex('ZZZZZZZZ'), throwsFormatException);
      expect(
        () => ieee754DecodeHex('3F800000', doublePrecision: true),
        throwsFormatException,
      );
      expect(() => ieee754DecodeBinary(''), throwsFormatException);
      expect(
        () => ieee754DecodeBinary('0011111110000000000000000000000'),
        throwsFormatException,
      );
      expect(
        () => ieee754DecodeBinary('00111111200000000000000000000000'),
        throwsFormatException,
      );
      expect(
        () => ieee754DecodeBinary(
          List<String>.filled(32, '0').join(),
          doublePrecision: true,
        ),
        throwsFormatException,
      );
    });
  });

  group('OKLCH Color Converter', () {
    test('converts between sRGB and OKLCH', () {
      final red = rgbToOklch(255, 0, 0);
      expect(red.l, closeTo(0.627955, 1e-5));
      expect(red.c, closeTo(0.257683, 1e-5));
      expect(red.h, closeTo(29.2339, 1e-3));
      expect(rgbToOklch(0, 255, 0).h, closeTo(142.4953, 1e-3));
      expect(rgbToOklch(0, 0, 255).h, closeTo(264.0520, 1e-3));
      final white = rgbToOklch(255, 255, 255);
      expect(white.l, closeTo(1, 1e-4));
      expect(white.c, closeTo(0, 1e-4));
      expect(white.h, 0);
      final black = rgbToOklch(0, 0, 0);
      expect(black.l, closeTo(0, 1e-6));
      expect(black.c, closeTo(0, 1e-6));
      expect(black.h, 0);
      final blueish = rgbToOklch(51, 102, 255);
      expect(blueish.l, closeTo(0.572594, 1e-5));
      expect(blueish.c, closeTo(0.233752, 1e-5));
      expect(blueish.h, closeTo(265.2836, 1e-3));
      expect(
        const OklchColor(l: 0.627955, c: 0.257683, h: 29.2339).css,
        'oklch(62.80% 0.2577 29.23)',
      );

      for (final rgb in [
        [255, 0, 0],
        [0, 255, 0],
        [0, 0, 255],
        [51, 102, 255],
        [255, 128, 0],
      ]) {
        final oklch = rgbToOklch(rgb[0], rgb[1], rgb[2]);
        final converted = oklchToRgb(oklch.l, oklch.c, oklch.h);
        expect([converted.r, converted.g, converted.b], rgb, reason: '$rgb');
      }
      final clipped = oklchToRgb(0.7, 0.4, 30);
      expect(clipped.r, inInclusiveRange(0, 255));
      expect(clipped.g, inInclusiveRange(0, 255));
      expect(clipped.b, inInclusiveRange(0, 255));
    });

    test('parses OKLCH values and validates ranges', () {
      final parsed = parseOklchValues('0.627955 0.257683 29.2339');
      expect(parsed.l, closeTo(0.627955, 1e-9));
      expect(parsed.c, closeTo(0.257683, 1e-9));
      expect(parsed.h, closeTo(29.2339, 1e-9));
      final commas = parseOklchValues('0.5, 0.1, 200');
      expect(commas.h, 200);
      expect(() => parseOklchValues('1 2'), throwsFormatException);
      expect(() => parseOklchValues('a b c'), throwsFormatException);
      expect(() => parseOklchValues(''), throwsFormatException);
      expect(() => parseOklchValues('1.5 0.1 20'), throwsArgumentError);
      expect(() => rgbToOklch(-1, 0, 0), throwsArgumentError);
      expect(() => rgbToOklch(0, 256, 0), throwsArgumentError);
      expect(() => oklchToRgb(-0.1, 0.1, 20), throwsArgumentError);
      expect(() => oklchToRgb(1.1, 0.1, 20), throwsArgumentError);
      expect(() => oklchToRgb(0.5, -0.1, 20), throwsArgumentError);
      expect(() => oklchToRgb(0.5, 0.1, double.nan), throwsArgumentError);
      expect(() => oklchToRgb(double.nan, 0.1, 20), throwsArgumentError);
    });
  });

  group('Angle Converter', () {
    test('converts angular units and negative angles', () {
      expect(angleConversionUnits.length, 7);
      expect(
        convertAngle(value: 180, fromUnitId: 'deg', toUnitId: 'rad'),
        closeTo(math.pi, 1e-12),
      );
      expect(
        convertAngle(value: 180, fromUnitId: 'deg', toUnitId: 'grad'),
        closeTo(200, 1e-9),
      );
      expect(
        convertAngle(value: 180, fromUnitId: 'deg', toUnitId: 'turn'),
        closeTo(0.5, 1e-12),
      );
      expect(
        convertAngle(value: 1, fromUnitId: 'deg', toUnitId: 'arcmin'),
        closeTo(60, 1e-9),
      );
      expect(
        convertAngle(value: 1, fromUnitId: 'arcmin', toUnitId: 'arcsec'),
        closeTo(60, 1e-9),
      );
      expect(
        convertAngle(value: 180, fromUnitId: 'deg', toUnitId: 'arcsec'),
        closeTo(648000, 1e-6),
      );
      expect(
        convertAngle(value: 180, fromUnitId: 'deg', toUnitId: 'mrad'),
        closeTo(3141.59265359, 1e-6),
      );
      expect(
        convertAngle(value: 1, fromUnitId: 'rad', toUnitId: 'deg'),
        closeTo(57.2957795131, 1e-9),
      );
      expect(
        convertAngle(value: 1, fromUnitId: 'turn', toUnitId: 'deg'),
        closeTo(360, 1e-9),
      );
      expect(
        convertAngle(value: 1, fromUnitId: 'grad', toUnitId: 'deg'),
        closeTo(0.9, 1e-12),
      );
      expect(
        convertAngle(value: 1000, fromUnitId: 'mrad', toUnitId: 'rad'),
        closeTo(1, 1e-12),
      );
      expect(
        convertAngle(value: -90, fromUnitId: 'deg', toUnitId: 'rad'),
        closeTo(-math.pi / 2, 1e-12),
      );
      expect(convertAngle(value: 0, fromUnitId: 'deg', toUnitId: 'turn'), 0);
      expect(
        () =>
            convertAngle(value: double.nan, fromUnitId: 'deg', toUnitId: 'rad'),
        throwsArgumentError,
      );
      expect(
        () => convertAngle(
          value: double.infinity,
          fromUnitId: 'deg',
          toUnitId: 'rad',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertAngle(value: 1, fromUnitId: 'nope', toUnitId: 'rad'),
        throwsArgumentError,
      );
      expect(
        () => convertAngle(value: 1, fromUnitId: 'deg', toUnitId: 'nope'),
        throwsArgumentError,
      );
    });

    test('formats angle values', () {
      expect(formatAngle(0), '0');
      expect(formatAngle(-0.0), '0');
      expect(formatAngle(1), '1');
      expect(formatAngle(-1), '-1');
      expect(formatAngle(1.5), '1.5');
      expect(formatAngle(123.456789), '123.4568');
      expect(formatAngle(1e-5), '1e-5');
      expect(formatAngle(-1e-5), '-1e-5');
      expect(formatAngle(1 / 1e9), '1e-9');
      expect(formatAngle(1e12), '1e+12');
      expect(formatAngle(double.nan), '');
      expect(formatAngle(double.infinity), '');
    });
  });

  group('ASCII Table', () {
    test('exposes 128 ASCII entries with code representations', () {
      expect(asciiTableEntries.length, 128);
      final nul = asciiTableEntries.first;
      expect(nul.code, 0);
      expect(nul.abbreviation, 'NUL');
      expect(nul.display, 'NUL');
      expect(nul.description, 'Null');
      expect(nul.hex, '00');
      expect(nul.octal, '000');
      expect(nul.binary, '0000000');
      expect(nul.htmlEntity, '&#0;');
      expect(nul.isControl, isTrue);
      final space = asciiTableEntries[32];
      expect(space.code, 32);
      expect(space.display, 'SP');
      expect(space.description, 'Space');
      expect(space.isControl, isFalse);
      expect(space.octal, '040');
      expect(space.binary, '0100000');
      final upperA = asciiTableEntries[65];
      expect(upperA.char, 'A');
      expect(upperA.display, 'A');
      expect(upperA.description, 'Uppercase Letter A');
      expect(upperA.hex, '41');
      expect(upperA.octal, '101');
      expect(upperA.binary, '1000001');
      expect(upperA.htmlEntity, '&#65;');
      final lowerA = asciiTableEntries[97];
      expect(lowerA.description, 'Lowercase Letter a');
      final del = asciiTableEntries[127];
      expect(del.display, 'DEL');
      expect(del.description, 'Delete');
      expect(del.hex, '7F');
      expect(del.binary, '1111111');
      expect(del.isControl, isTrue);
    });

    test('searches by code, hex, name, and character', () {
      expect(searchAsciiEntries('').length, 128);
      expect(searchAsciiEntries('   ').length, 128);
      final byCode = searchAsciiEntries('65');
      expect(byCode.length, 1);
      expect(byCode.single.code, 65);
      final byHex = searchAsciiEntries('0x41');
      expect(byHex.single.code, 65);
      final byName = searchAsciiEntries('line feed');
      expect(byName.single.code, 10);
      expect(byName.single.abbreviation, 'LF');
      expect(searchAsciiEntries('LF').single.code, 10);
      expect(searchAsciiEntries('uppercase letter z').single.code, 90);
      expect(
        searchAsciiEntries('DEL').any((entry) => entry.code == 127),
        isTrue,
      );
      expect(searchAsciiEntries('zzzz'), isEmpty);
    });
  });

  group('Image Color Tint', () {
    test('blends tint colors with normal, multiply, screen, and overlay', () {
      final source = img.Image(width: 2, height: 1, numChannels: 4);
      source.setPixelRgba(0, 0, 100, 150, 200, 128);
      source.setPixelRgba(1, 0, 10, 20, 30, 255);

      final normal = ImageColorTint.apply(
        source,
        red: 200,
        green: 100,
        blue: 50,
        strength: 0.5,
      );
      expect(normal.getPixel(0, 0).r, 150);
      expect(normal.getPixel(0, 0).g, 125);
      expect(normal.getPixel(0, 0).b, 125);
      expect(normal.getPixel(0, 0).a, 128);
      expect(normal.getPixel(1, 0).r, 105);
      expect(normal.getPixel(1, 0).g, 60);
      expect(normal.getPixel(1, 0).b, 40);

      final multiply = ImageColorTint.apply(
        source,
        red: 255,
        green: 128,
        blue: 0,
        strength: 1,
        mode: 'multiply',
      );
      expect(multiply.getPixel(0, 0).r, 100);
      expect(multiply.getPixel(0, 0).g, 75);
      expect(multiply.getPixel(0, 0).b, 0);
      expect(multiply.getPixel(1, 0).r, 10);
      expect(multiply.getPixel(1, 0).g, 10);
      expect(multiply.getPixel(1, 0).b, 0);

      final screen = ImageColorTint.apply(
        source,
        red: 0,
        green: 128,
        blue: 255,
        strength: 1,
        mode: 'screen',
      );
      expect(screen.getPixel(0, 0).r, 100);
      expect(screen.getPixel(0, 0).g, 203);
      expect(screen.getPixel(0, 0).b, 255);
      expect(screen.getPixel(1, 0).r, 10);
      expect(screen.getPixel(1, 0).g, 138);
      expect(screen.getPixel(1, 0).b, 255);

      final overlay = ImageColorTint.apply(
        source,
        red: 100,
        green: 200,
        blue: 128,
        strength: 1,
        mode: 'overlay',
      );
      expect(overlay.getPixel(0, 0).r, 78);
      expect(overlay.getPixel(0, 0).g, 210);
      expect(overlay.getPixel(0, 0).b, 200);
      expect(overlay.getPixel(0, 0).a, 128);
      expect(overlay.getPixel(1, 0).r, 8);
      expect(overlay.getPixel(1, 0).g, 31);
      expect(overlay.getPixel(1, 0).b, 30);
      expect(source.getPixel(0, 0).r, 100);

      final dry = ImageColorTint.apply(
        source,
        red: 200,
        green: 100,
        blue: 50,
        strength: 0,
      );
      expect(dry.getPixel(0, 0).r, 100);
      expect(dry.getPixel(1, 0).b, 30);

      expect(
        () => ImageColorTint.apply(source, red: -1, green: 0, blue: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageColorTint.apply(source, red: 256, green: 0, blue: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageColorTint.apply(
          source,
          red: 0,
          green: 0,
          blue: 0,
          strength: -0.1,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorTint.apply(
          source,
          red: 0,
          green: 0,
          blue: 0,
          strength: 1.1,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorTint.apply(
          source,
          red: 0,
          green: 0,
          blue: 0,
          strength: double.nan,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorTint.apply(
          source,
          red: 0,
          green: 0,
          blue: 0,
          mode: 'bad',
        ),
        throwsArgumentError,
      );
    });

    test('encodes tinted images and validates options', () {
      final source = img.Image(width: 2, height: 2, numChannels: 4);
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 2; x++) {
          source.setPixelRgba(x, y, 100, 150, 200, 255);
        }
      }
      final png = Uint8List.fromList(img.encodePng(source));
      final tintedPng = img.decodePng(
        ImageColorTint.applyBytes(
          png,
          red: 200,
          green: 100,
          blue: 50,
          strength: 0.5,
        ),
      );
      expect(tintedPng, isNotNull);
      expect(tintedPng!.getPixel(0, 0).r, 150);
      expect(tintedPng.getPixel(0, 0).g, 125);
      final jpg = ImageColorTint.applyBytes(
        png,
        red: 200,
        green: 100,
        blue: 50,
        outputFormat: 'jpeg',
        jpegQuality: 80,
      );
      expect(img.decodeJpg(jpg), isNotNull);
      expect(
        () => ImageColorTint.applyBytes(
          png,
          red: 0,
          green: 0,
          blue: 0,
          outputFormat: 'gif',
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorTint.applyBytes(
          png,
          red: 0,
          green: 0,
          blue: 0,
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorTint.applyBytes(
          png,
          red: 0,
          green: 0,
          blue: 0,
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorTint.applyBytes(
          Uint8List.fromList([1, 2, 3]),
          red: 0,
          green: 0,
          blue: 0,
        ),
        throwsFormatException,
      );
    });
  });

  group('Password Policy Checker', () {
    test('evaluates configurable password rules', () {
      final strong = evaluatePasswordPolicy('Dexor#2026!Strong');
      expect(strong.checks.length, 6);
      expect(strong.allPassed, isTrue);
      expect(strong.status, 'Compliant');
      expect(strong.passedCount, 6);
      expect(strong.failedChecks, isEmpty);
      expect(strong.checks.map((check) => check.title).toList(), [
        'Minimum length of 12',
        'Uppercase letter',
        'Lowercase letter',
        'Digit',
        'Symbol',
        'Not a common password',
      ]);
      expect(
        formatPasswordPolicyReport(strong),
        startsWith('Status: Compliant (6/6)'),
      );

      final weak = evaluatePasswordPolicy('password');
      expect(weak.allPassed, isFalse);
      expect(weak.status, 'Non-compliant');
      expect(weak.passedCount, 1);
      expect(weak.failedChecks.map((check) => check.title).toList(), [
        'Minimum length of 12',
        'Uppercase letter',
        'Digit',
        'Symbol',
        'Not a common password',
      ]);
      expect(
        formatPasswordPolicyReport(weak),
        contains('[FAIL] Minimum length of 12'),
      );

      final relaxed = evaluatePasswordPolicy(
        'abcdefgh',
        options: const PasswordPolicyOptions(
          minLength: 8,
          requireUppercase: false,
          requireLowercase: false,
          requireDigit: false,
          requireSymbol: false,
          disallowCommon: false,
        ),
      );
      expect(relaxed.checks.length, 1);
      expect(relaxed.allPassed, isTrue);

      final symbolOnly = const PasswordPolicyOptions(
        minLength: 1,
        requireUppercase: false,
        requireLowercase: false,
        requireDigit: false,
        requireSymbol: true,
        disallowCommon: false,
      );
      expect(
        evaluatePasswordPolicy('abc def', options: symbolOnly).allPassed,
        isFalse,
      );
      expect(
        evaluatePasswordPolicy('abc!def', options: symbolOnly).allPassed,
        isTrue,
      );

      final common = evaluatePasswordPolicy('Password');
      expect(
        common.checks
            .firstWhere((check) => check.title == 'Not a common password')
            .passed,
        isFalse,
      );
      expect(
        () => evaluatePasswordPolicy(
          'anything',
          options: const PasswordPolicyOptions(minLength: 0),
        ),
        throwsArgumentError,
      );
      expect(
        () => evaluatePasswordPolicy(
          'anything',
          options: const PasswordPolicyOptions(minLength: -5),
        ),
        throwsArgumentError,
      );
    });
  });

  group('Temperature Converter', () {
    test('converts Celsius, Fahrenheit, Kelvin, and Rankine', () {
      expect(temperatureConversionUnits.length, 4);
      expect(
        convertTemperature(value: 0, fromUnitId: 'c', toUnitId: 'f'),
        closeTo(32, 1e-9),
      );
      expect(
        convertTemperature(value: 0, fromUnitId: 'c', toUnitId: 'k'),
        closeTo(273.15, 1e-9),
      );
      expect(
        convertTemperature(value: 0, fromUnitId: 'c', toUnitId: 'r'),
        closeTo(491.67, 1e-9),
      );
      expect(
        convertTemperature(value: 100, fromUnitId: 'c', toUnitId: 'f'),
        closeTo(212, 1e-9),
      );
      expect(
        convertTemperature(value: 100, fromUnitId: 'c', toUnitId: 'k'),
        closeTo(373.15, 1e-9),
      );
      expect(
        convertTemperature(value: 32, fromUnitId: 'f', toUnitId: 'c'),
        closeTo(0, 1e-9),
      );
      expect(
        convertTemperature(value: 212, fromUnitId: 'f', toUnitId: 'c'),
        closeTo(100, 1e-9),
      );
      expect(
        convertTemperature(value: 273.15, fromUnitId: 'k', toUnitId: 'c'),
        closeTo(0, 1e-9),
      );
      expect(
        convertTemperature(value: 0, fromUnitId: 'k', toUnitId: 'c'),
        closeTo(-273.15, 1e-9),
      );
      expect(
        convertTemperature(value: 491.67, fromUnitId: 'r', toUnitId: 'c'),
        closeTo(0, 1e-9),
      );
      expect(
        convertTemperature(value: 0, fromUnitId: 'r', toUnitId: 'c'),
        closeTo(-273.15, 1e-9),
      );
      expect(
        convertTemperature(value: -40, fromUnitId: 'c', toUnitId: 'f'),
        closeTo(-40, 1e-9),
      );
      expect(
        convertTemperature(value: 1, fromUnitId: 'k', toUnitId: 'c'),
        closeTo(-272.15, 1e-9),
      );
      expect(
        () => convertTemperature(
          value: double.nan,
          fromUnitId: 'c',
          toUnitId: 'f',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertTemperature(
          value: double.infinity,
          fromUnitId: 'c',
          toUnitId: 'f',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertTemperature(value: 1, fromUnitId: 'nope', toUnitId: 'c'),
        throwsArgumentError,
      );
      expect(
        () => convertTemperature(value: 1, fromUnitId: 'c', toUnitId: 'nope'),
        throwsArgumentError,
      );
    });

    test('formats temperature values', () {
      expect(formatTemperature(0), '0');
      expect(formatTemperature(-0.0), '0');
      expect(formatTemperature(1), '1');
      expect(formatTemperature(-1), '-1');
      expect(formatTemperature(1.5), '1.5');
      expect(formatTemperature(123.456789), '123.4568');
      expect(formatTemperature(1e-5), '1e-5');
      expect(formatTemperature(-1e-5), '-1e-5');
      expect(formatTemperature(1 / 1e9), '1e-9');
      expect(formatTemperature(1e12), '1e+12');
      expect(formatTemperature(double.nan), '');
      expect(formatTemperature(double.infinity), '');
    });
  });

  group('CSS Grid Generator', () {
    test('builds grid CSS from options', () {
      final defaultCss = buildGridCss(const GridOptions());
      expect(
        defaultCss,
        '.grid-container {\n'
        '  display: grid;\n'
        '  grid-template-columns: repeat(3, 1fr);\n'
        '  justify-items: stretch;\n'
        '  align-items: stretch;\n'
        '  grid-auto-flow: row;\n'
        '  gap: 16px;\n'
        '}',
      );
      final custom = buildGridCss(
        const GridOptions(
          columns: 4,
          justifyItems: 'center',
          alignItems: 'start',
          autoFlow: 'column dense',
          gap: 0,
        ),
      );
      expect(custom, contains('grid-template-columns: repeat(4, 1fr);'));
      expect(custom, contains('justify-items: center;'));
      expect(custom, contains('align-items: start;'));
      expect(custom, contains('grid-auto-flow: column dense;'));
      expect(custom, contains('gap: 0px;'));
      final fractional = buildGridCss(
        const GridOptions(columns: 12, autoFlow: 'row dense', gap: 12.5),
      );
      expect(fractional, contains('repeat(12, 1fr)'));
      expect(fractional, contains('gap: 12.5px;'));
    });

    test('validates grid options', () {
      expect(
        () => buildGridCss(const GridOptions(columns: 0)),
        throwsArgumentError,
      );
      expect(
        () => buildGridCss(const GridOptions(columns: 13)),
        throwsArgumentError,
      );
      expect(
        () => buildGridCss(const GridOptions(justifyItems: 'nope')),
        throwsArgumentError,
      );
      expect(
        () => buildGridCss(const GridOptions(alignItems: 'nope')),
        throwsArgumentError,
      );
      expect(
        () => buildGridCss(const GridOptions(autoFlow: 'diagonal')),
        throwsArgumentError,
      );
      expect(
        () => buildGridCss(const GridOptions(gap: -1)),
        throwsArgumentError,
      );
      expect(
        () => buildGridCss(const GridOptions(gap: double.infinity)),
        throwsArgumentError,
      );
    });
  });

  group('Text Reverser', () {
    test('reverses characters, words, and lines', () {
      expect(reverseTextCharacters(''), '');
      expect(reverseTextCharacters('abc'), 'cba');
      expect(reverseTextCharacters('a😀b'), 'b😀a');
      expect(reverseTextCharacters('ab\ncd'), 'dc\nba');

      expect(reverseTextWords(''), '');
      expect(reverseTextWords('one two three'), 'three two one');
      expect(reverseTextWords('  one  two '), '  two  one ');
      expect(reverseTextWords('single'), 'single');
      expect(reverseTextWords('   '), '   ');
      expect(reverseTextWords('one\ntwo\tthree'), 'three\ntwo\tone');

      expect(reverseTextLines(''), '');
      expect(reverseTextLines('a\nb\nc'), 'c\nb\na');
      expect(reverseTextLines('a\r\nb\rc'), 'c\nb\na');
      expect(reverseTextLines('single'), 'single');
    });

    test('preserves surrounding whitespace and Unicode words', () {
      expect(reverseTextWords('\n  alpha   beta  \n'), '\n  beta   alpha  \n');
      expect(reverseTextCharacters('Dexor 😀'), '😀 roxeD');
      expect(reverseTextLines('first\n\nlast'), 'last\n\nfirst');
    });
  });

  group('Image Curves', () {
    test('builds LUTs and parses control points', () {
      final linear = buildCurveLut(const [
        CurvePoint(0, 0),
        CurvePoint(255, 255),
      ]);
      expect(linear.length, 256);
      for (var value = 0; value <= 255; value++) {
        expect(linear[value], value);
      }
      final bright = buildCurveLut(const [
        CurvePoint(0, 0),
        CurvePoint(128, 160),
        CurvePoint(255, 255),
      ]);
      expect(bright[0], 0);
      expect(bright[64], 80);
      expect(bright[128], 160);
      expect(bright[192], 208);
      expect(bright[255], 255);
      final invert = buildCurveLut(const [
        CurvePoint(0, 255),
        CurvePoint(255, 0),
      ]);
      expect(invert[0], 255);
      expect(invert[128], 127);
      expect(invert[255], 0);
      final clippedStart = buildCurveLut(const [
        CurvePoint(64, 20),
        CurvePoint(192, 220),
      ]);
      expect(clippedStart[0], 20);
      expect(clippedStart[64], 20);
      expect(clippedStart[128], 120);
      expect(clippedStart[192], 220);
      expect(clippedStart[255], 220);

      final parsed = parseCurvePoints('0,0; 128,160; 255,255');
      expect(parsed.length, 3);
      expect(parsed[1].input, 128);
      expect(parsed[1].output, 160);
      expect(parseCurvePoints('0:0\n128 148\n255:223').length, 3);
      expect(formatCurvePoints(parsed), '0,0; 128,160; 255,255');
      expect(
        formatCurvePoints(const [CurvePoint(0, 0), CurvePoint(255, 255)]),
        '0,0; 255,255',
      );

      expect(() => parseCurvePoints(''), throwsFormatException);
      expect(() => parseCurvePoints('0,0'), throwsFormatException);
      expect(() => parseCurvePoints('0,0; 0,255'), throwsFormatException);
      expect(() => parseCurvePoints('300,0; 255,255'), throwsFormatException);
      expect(() => parseCurvePoints('0,-1; 255,255'), throwsFormatException);
      expect(() => parseCurvePoints('a,b; 255,255'), throwsFormatException);
      expect(() => parseCurvePoints('1,2,3; 255,255'), throwsFormatException);
      expect(
        () => buildCurveLut(const [CurvePoint(0, 0)]),
        throwsArgumentError,
      );
      expect(
        () => buildCurveLut(const [CurvePoint(0, 0), CurvePoint(256, 255)]),
        throwsArgumentError,
      );
      expect(
        () => buildCurveLut(const [CurvePoint(0, 0), CurvePoint(128, 256)]),
        throwsArgumentError,
      );
      expect(
        () => buildCurveLut(const [CurvePoint(128, 0), CurvePoint(128, 255)]),
        throwsArgumentError,
      );
    });

    test('applies curves to RGB or single channels and encodes images', () {
      final source = img.Image(width: 2, height: 1, numChannels: 4);
      source.setPixelRgba(0, 0, 64, 128, 192, 77);
      source.setPixelRgba(1, 0, 0, 255, 10, 200);
      final brightPoints = const [
        CurvePoint(0, 0),
        CurvePoint(128, 160),
        CurvePoint(255, 255),
      ];
      final rgb = ImageCurves.apply(source, points: brightPoints);
      expect(rgb.getPixel(0, 0).r.toInt(), 80);
      expect(rgb.getPixel(0, 0).g.toInt(), 160);
      expect(rgb.getPixel(0, 0).b.toInt(), 208);
      expect(rgb.getPixel(0, 0).a.toInt(), 77);
      expect(rgb.getPixel(1, 0).r.toInt(), 0);
      expect(rgb.getPixel(1, 0).g.toInt(), 255);
      expect(rgb.getPixel(1, 0).b.toInt(), 13);
      expect(rgb.getPixel(1, 0).a.toInt(), 200);
      expect(source.getPixel(0, 0).r.toInt(), 64);

      final invertPoints = const [CurvePoint(0, 255), CurvePoint(255, 0)];
      final redOnly = ImageCurves.apply(
        source,
        points: invertPoints,
        channel: 'red',
      );
      expect(redOnly.getPixel(0, 0).r.toInt(), 191);
      expect(redOnly.getPixel(0, 0).g.toInt(), 128);
      expect(redOnly.getPixel(0, 0).b.toInt(), 192);
      expect(redOnly.getPixel(0, 0).a.toInt(), 77);
      expect(redOnly.getPixel(1, 0).r.toInt(), 255);
      expect(redOnly.getPixel(1, 0).b.toInt(), 10);

      final greenOnly = ImageCurves.apply(
        source,
        points: brightPoints,
        channel: 'green',
      );
      expect(greenOnly.getPixel(0, 0).r.toInt(), 64);
      expect(greenOnly.getPixel(0, 0).g.toInt(), 160);
      expect(greenOnly.getPixel(0, 0).b.toInt(), 192);
      final blueOnly = ImageCurves.apply(
        source,
        points: brightPoints,
        channel: 'blue',
      );
      expect(blueOnly.getPixel(0, 0).r.toInt(), 64);
      expect(blueOnly.getPixel(0, 0).g.toInt(), 128);
      expect(blueOnly.getPixel(0, 0).b.toInt(), 208);
      expect(
        () => ImageCurves.apply(source, points: brightPoints, channel: 'nope'),
        throwsArgumentError,
      );

      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final pngOut = ImageCurves.applyBytes(pngBytes, points: brightPoints);
      final decodedPng = img.decodePng(pngOut)!;
      expect(decodedPng.getPixel(0, 0).r.toInt(), 80);
      expect(decodedPng.getPixel(0, 0).g.toInt(), 160);
      expect(decodedPng.getPixel(0, 0).b.toInt(), 208);
      expect(decodedPng.getPixel(0, 0).a.toInt(), 77);

      final jpgOut = ImageCurves.applyBytes(
        pngBytes,
        points: const [CurvePoint(0, 0), CurvePoint(255, 255)],
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      final decodedJpg = img.decodeJpg(jpgOut)!;
      expect(decodedJpg.width, 2);
      expect(decodedJpg.height, 1);

      expect(
        () => ImageCurves.applyBytes(
          Uint8List.fromList([1, 2, 3]),
          points: const [CurvePoint(0, 0), CurvePoint(255, 255)],
        ),
        throwsFormatException,
      );
      expect(
        () => ImageCurves.applyBytes(
          pngBytes,
          points: const [CurvePoint(0, 0), CurvePoint(255, 255)],
          outputFormat: 'bmp',
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageCurves.applyBytes(
          pngBytes,
          points: const [CurvePoint(0, 0), CurvePoint(255, 255)],
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageCurves.applyBytes(
          pngBytes,
          points: const [CurvePoint(0, 0), CurvePoint(255, 255)],
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Paper Size Converter', () {
    test('looks up paper sizes and converts dimensions', () {
      expect(paperSizeCatalog.length, 40);
      final a4 = paperSizeById('a4');
      expect(a4.name, 'A4');
      expect(a4.widthMm, 210);
      expect(a4.heightMm, 297);
      expect(a4.label, 'A4 (210 × 297 mm)');
      final portrait = paperDimensionsMm('a4');
      expect(portrait.width, 210);
      expect(portrait.height, 297);
      final landscape = paperDimensionsMm('a4', orientation: 'landscape');
      expect(landscape.width, 297);
      expect(landscape.height, 210);
      expect(paperDimensionsMm('a0').width, 841);
      expect(paperDimensionsMm('a0').height, 1189);
      expect(paperDimensionsMm('letter').width, closeTo(215.9, 1e-9));
      expect(paperDimensionsMm('letter').height, closeTo(279.4, 1e-9));
      expect(paperDimensionsMm('ledger').width, closeTo(431.8, 1e-9));
      expect(paperDimensionsMm('executive').width, closeTo(184.15, 1e-9));
      expect(paperAreaMm2('a4'), 62370);

      expect(
        paperDimensionsInUnit('a4', unitId: 'cm').width,
        closeTo(21, 1e-9),
      );
      expect(
        paperDimensionsInUnit('a4', unitId: 'in').height,
        closeTo(297 / 25.4, 1e-9),
      );
      expect(
        paperDimensionsInUnit('a4', unitId: 'pt').width,
        closeTo(210 * 72 / 25.4, 1e-9),
      );
      final px300 = paperDimensionsInUnit('a4', unitId: 'px', dpi: 300);
      expect(px300.width.round(), 2480);
      expect(px300.height.round(), 3508);
      final px150Landscape = paperDimensionsInUnit(
        'a4',
        orientation: 'landscape',
        unitId: 'px',
        dpi: 150,
      );
      expect(px150Landscape.width.round(), 1754);
      expect(px150Landscape.height.round(), 1240);

      expect(
        convertPaperLength(value: 1, fromUnitId: 'in', toUnitId: 'pt'),
        closeTo(72, 1e-9),
      );
      expect(
        convertPaperLength(value: 25.4, fromUnitId: 'mm', toUnitId: 'in'),
        closeTo(1, 1e-9),
      );
      expect(
        convertPaperLength(
          value: 300,
          fromUnitId: 'px',
          toUnitId: 'in',
          dpi: 300,
        ),
        closeTo(1, 1e-9),
      );
      expect(
        convertPaperLength(value: 1, fromUnitId: 'cm', toUnitId: 'mm'),
        closeTo(10, 1e-9),
      );

      expect(() => paperSizeById('nope'), throwsArgumentError);
      expect(
        () => paperDimensionsMm('a4', orientation: 'sideways'),
        throwsArgumentError,
      );
      expect(
        () => paperDimensionsInUnit('a4', unitId: 'nope'),
        throwsArgumentError,
      );
      expect(
        () => paperDimensionsInUnit('a4', unitId: 'px', dpi: 0),
        throwsArgumentError,
      );
      expect(
        () => paperDimensionsInUnit('a4', unitId: 'px', dpi: 2401),
        throwsArgumentError,
      );
      expect(
        () => paperDimensionsInUnit('a4', unitId: 'px', dpi: double.nan),
        throwsArgumentError,
      );
      expect(
        () => convertPaperLength(
          value: double.infinity,
          fromUnitId: 'mm',
          toUnitId: 'cm',
        ),
        throwsArgumentError,
      );
    });

    test('formats paper values and validates units', () {
      expect(formatPaperValue(0), '0');
      expect(formatPaperValue(-0.0), '0');
      expect(formatPaperValue(210), '210');
      expect(formatPaperValue(215.9), '215.9');
      expect(formatPaperValue(8.267716), '8.27');
      expect(formatPaperValue(210, decimals: 0), '210');
      expect(formatPaperValue(1, decimals: 0), '1');
      expect(formatPaperValue(0.004), '0');
      expect(formatPaperValue(double.nan), '');
      expect(formatPaperValue(double.infinity), '');
      expect(() => paperLengthToMm(1, 'nope'), throwsArgumentError);
      expect(() => paperLengthToMm(1, 'px', dpi: 0), throwsArgumentError);
      expect(() => paperMmToUnit(1, 'nope'), throwsArgumentError);
      expect(() => paperMmToUnit(1, 'px', dpi: 0), throwsArgumentError);
      expect(
        () => convertPaperLength(value: 1, fromUnitId: 'mm', toUnitId: 'nope'),
        throwsArgumentError,
      );
    });
  });

  group('CSS Filter Generator', () {
    test('builds CSS filter rules and skips defaults', () {
      expect(
        buildFilterCss(const FilterOptions()),
        '.filtered {\n  filter: none;\n}',
      );
      expect(
        buildFilterCss(
          const FilterOptions(
            blur: 4,
            brightness: 120,
            contrast: 110,
            grayscale: 100,
            hueRotate: -90,
            invert: 25,
            opacity: 50,
            saturate: 80,
            sepia: 20,
          ),
        ),
        '.filtered {\n'
        '  filter: blur(4px) brightness(120%) contrast(110%) '
        'grayscale(100%) hue-rotate(-90deg) invert(25%) opacity(50%) '
        'saturate(80%) sepia(20%);\n'
        '}',
      );
      expect(
        buildFilterCss(const FilterOptions(blur: 2.5, contrast: 150)),
        contains('filter: blur(2.5px) contrast(150%);'),
      );
      expect(
        buildFilterCss(const FilterOptions(opacity: 0, hueRotate: 360)),
        contains('filter: hue-rotate(360deg) opacity(0%);'),
      );
      expect(
        buildFilterCss(const FilterOptions(grayscale: 100, invert: 100)),
        contains('filter: grayscale(100%) invert(100%);'),
      );
    });

    test('validates filter option ranges', () {
      expect(
        () => buildFilterCss(const FilterOptions(blur: -1)),
        throwsArgumentError,
      );
      expect(
        () => buildFilterCss(const FilterOptions(blur: 51)),
        throwsArgumentError,
      );
      expect(
        () => buildFilterCss(const FilterOptions(brightness: -1)),
        throwsArgumentError,
      );
      expect(
        () => buildFilterCss(const FilterOptions(brightness: 201)),
        throwsArgumentError,
      );
      expect(
        () => buildFilterCss(const FilterOptions(contrast: 201)),
        throwsArgumentError,
      );
      expect(
        () => buildFilterCss(const FilterOptions(grayscale: 101)),
        throwsArgumentError,
      );
      expect(
        () => buildFilterCss(const FilterOptions(hueRotate: 361)),
        throwsArgumentError,
      );
      expect(
        () => buildFilterCss(const FilterOptions(hueRotate: -361)),
        throwsArgumentError,
      );
      expect(
        () => buildFilterCss(const FilterOptions(invert: 101)),
        throwsArgumentError,
      );
      expect(
        () => buildFilterCss(const FilterOptions(opacity: 101)),
        throwsArgumentError,
      );
      expect(
        () => buildFilterCss(const FilterOptions(saturate: 201)),
        throwsArgumentError,
      );
      expect(
        () => buildFilterCss(const FilterOptions(sepia: 101)),
        throwsArgumentError,
      );
      expect(
        () => buildFilterCss(const FilterOptions(blur: double.nan)),
        throwsArgumentError,
      );
    });
  });

  group('SRI Hash Generator', () {
    test('computes SHA-256, SHA-384, and SHA-512 integrity values', () {
      final bytes = utf8.encode('console.log("hello");');
      expect(
        computeSriHash(bytes),
        'sha256-N4H5TqgSuzNDfekEngS8OvQaDnOXFksFc3nAjDsKxIk=',
      );
      expect(
        computeSriHash(bytes, algorithm: 'sha384'),
        'sha384-ym/3cF/gAcW1/eerNQGFaOSOuU2LHI6RYvChaVur/G+PkVozZ5Zo8Uu5R2S2zm7C',
      );
      expect(
        computeSriHash(bytes, algorithm: 'SHA-512'),
        'sha512-c5g0DxEoVwcCaB+QWnJdD75P2yC4xvGgTcS1WLgjrZc1zSzhcJ/U4kP4y92KvrbcUU9c+9GM73aMcrLd/z94vQ==',
      );
      final all = computeAllSriHashes(bytes);
      expect(all.keys.toList(), ['sha256', 'sha384', 'sha512']);
      expect(all['sha256'], computeSriHash(bytes));
      expect(
        computeSriHash(utf8.encode('')),
        'sha256-47DEQpj8HBSa+/TImW+5JCeuQeRkm5NMpJWZG3hSuFU=',
      );
      final binary = Uint8List.fromList([0, 1, 2, 255]);
      expect(
        computeSriHash(binary),
        'sha256-PR9XyYSXjvmKGDeMgWbBy47eAsA+62rufi8SHf7uPlY=',
      );
      expect(
        computeSriHash(binary, algorithm: 'sha384'),
        'sha384-St3kM/Gke9aLFDYmuZUaiSF696jyGypjaIW8KhcGaPvCjzYGhF4jHYHooEItHIwq',
      );
      expect(
        computeAllSriHashes(binary)['sha512'],
        'sha512-BfoCSlnGtwBcfLD8d+HroAC44VfQS20xLtCdr6tRrc0KUvX22XCekl8+iA0aVCRQbd9jToOZMTAtA6mr6+bsYw==',
      );
      expect(sriAlgorithms, ['sha256', 'sha384', 'sha512']);
      expect(sriAlgorithmLabels['sha256'], 'SHA-256');
    });

    test('rejects unknown SRI algorithms', () {
      expect(
        () => computeSriHash(const [], algorithm: 'md5'),
        throwsArgumentError,
      );
      expect(
        () => computeSriHash(const [], algorithm: 'sha1'),
        throwsArgumentError,
      );
      expect(
        () => computeSriHash(const [], algorithm: ''),
        throwsArgumentError,
      );
    });
  });

  group('Image Median Filter', () {
    test('removes isolated noise while preserving alpha', () {
      final source = img.Image(width: 3, height: 3, numChannels: 4);
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 3; x++) {
          source.setPixelRgba(x, y, 10, 20, 30, 255);
        }
      }
      source.setPixelRgba(1, 1, 250, 200, 100, 77);
      final filtered = ImageMedianFilter.apply(source, radius: 1);
      expect(filtered.getPixel(1, 1).r.toInt(), 10);
      expect(filtered.getPixel(1, 1).g.toInt(), 20);
      expect(filtered.getPixel(1, 1).b.toInt(), 30);
      expect(filtered.getPixel(1, 1).a.toInt(), 77);
      expect(filtered.getPixel(0, 0).r.toInt(), 10);
      expect(filtered.getPixel(0, 0).a.toInt(), 255);
      expect(source.getPixel(1, 1).r.toInt(), 250);
      final wider = ImageMedianFilter.apply(source, radius: 2);
      expect(wider.getPixel(1, 1).r.toInt(), 10);
      expect(wider.getPixel(1, 1).a.toInt(), 77);
      final widerCorner = ImageMedianFilter.apply(source, radius: 2);
      expect(widerCorner.getPixel(0, 0).r.toInt(), 10);

      expect(
        () => ImageMedianFilter.apply(source, radius: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageMedianFilter.apply(source, radius: 4),
        throwsArgumentError,
      );
    });

    test('encodes median-filtered images and validates options', () {
      final source = img.Image(width: 2, height: 2, numChannels: 4);
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 2; x++) {
          source.setPixelRgba(x, y, 50, 60, 70, 128);
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final pngOut = ImageMedianFilter.applyBytes(pngBytes, radius: 1);
      final decodedPng = img.decodePng(pngOut)!;
      expect(decodedPng.width, 2);
      expect(decodedPng.height, 2);
      expect(decodedPng.getPixel(0, 0).r.toInt(), 50);
      expect(decodedPng.getPixel(0, 0).g.toInt(), 60);
      expect(decodedPng.getPixel(0, 0).b.toInt(), 70);
      expect(decodedPng.getPixel(0, 0).a.toInt(), 128);

      final jpgOut = ImageMedianFilter.applyBytes(
        pngBytes,
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      final decodedJpg = img.decodeJpg(jpgOut)!;
      expect(decodedJpg.width, 2);
      expect(decodedJpg.height, 2);

      expect(
        () => ImageMedianFilter.applyBytes(pngBytes, radius: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageMedianFilter.applyBytes(pngBytes, radius: 4),
        throwsArgumentError,
      );
      expect(
        () => ImageMedianFilter.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageMedianFilter.applyBytes(pngBytes, outputFormat: 'bmp'),
        throwsArgumentError,
      );
      expect(
        () => ImageMedianFilter.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageMedianFilter.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Time Unit Converter', () {
    test('converts durations across time units', () {
      expect(timeConversionUnits.length, 10);
      expect(
        convertTime(value: 1, fromUnitId: 'hour', toUnitId: 'min'),
        closeTo(60, 1e-9),
      );
      expect(
        convertTime(value: 1, fromUnitId: 'hour', toUnitId: 's'),
        closeTo(3600, 1e-9),
      );
      expect(
        convertTime(value: 1, fromUnitId: 'hour', toUnitId: 'ms'),
        closeTo(3600000, 1e-9),
      );
      expect(
        convertTime(value: 1, fromUnitId: 'hour', toUnitId: 'us'),
        closeTo(3.6e9, 1e-3),
      );
      expect(
        convertTime(value: 1, fromUnitId: 'hour', toUnitId: 'ns'),
        closeTo(3.6e12, 1e3),
      );
      expect(
        convertTime(value: 1, fromUnitId: 'day', toUnitId: 'hour'),
        closeTo(24, 1e-9),
      );
      expect(
        convertTime(value: 1, fromUnitId: 'week', toUnitId: 'day'),
        closeTo(7, 1e-9),
      );
      expect(
        convertTime(value: 1, fromUnitId: 'year', toUnitId: 'month'),
        closeTo(12, 1e-9),
      );
      expect(
        convertTime(value: 1, fromUnitId: 'month', toUnitId: 'day'),
        closeTo(30.436875, 1e-9),
      );
      expect(
        convertTime(value: 1, fromUnitId: 'year', toUnitId: 's'),
        closeTo(31556952, 1e-9),
      );
      expect(
        convertTime(value: 1, fromUnitId: 'ms', toUnitId: 'us'),
        closeTo(1000, 1e-9),
      );
      expect(
        convertTime(value: 0.5, fromUnitId: 'day', toUnitId: 'hour'),
        closeTo(12, 1e-9),
      );
      expect(
        convertTime(value: -1.5, fromUnitId: 'hour', toUnitId: 'min'),
        closeTo(-90, 1e-9),
      );
      expect(
        convertTime(value: 90, fromUnitId: 'min', toUnitId: 'hour'),
        closeTo(1.5, 1e-9),
      );
      expect(
        () =>
            convertTime(value: double.nan, fromUnitId: 'hour', toUnitId: 'min'),
        throwsArgumentError,
      );
      expect(
        () => convertTime(
          value: double.infinity,
          fromUnitId: 'hour',
          toUnitId: 'min',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertTime(value: 1, fromUnitId: 'nope', toUnitId: 's'),
        throwsArgumentError,
      );
      expect(
        () => convertTime(value: 1, fromUnitId: 's', toUnitId: 'nope'),
        throwsArgumentError,
      );
    });

    test('formats time values', () {
      expect(formatTimeValue(0), '0');
      expect(formatTimeValue(-0.0), '0');
      expect(formatTimeValue(1), '1');
      expect(formatTimeValue(-1.5), '-1.5');
      expect(formatTimeValue(60), '60');
      expect(formatTimeValue(0.000001), '0.000001');
      expect(formatTimeValue(0.001), '0.001');
      expect(formatTimeValue(1 / 3), '0.333333');
      expect(formatTimeValue(1e-7), '1e-7');
      expect(formatTimeValue(1e-9), '1e-9');
      expect(formatTimeValue(3.6e12), '3.6e+12');
      expect(formatTimeValue(1e12), '1e+12');
      expect(formatTimeValue(123.4567891), '123.456789');
      expect(formatTimeValue(double.nan), '');
      expect(formatTimeValue(double.infinity), '');
    });
  });

  group('Sitemap Generator', () {
    test('parses URL entries and builds sitemap XML', () {
      final entries = parseSitemapLines(
        'https://example.com/\n\n'
        ' https://example.com/about | 2026-01-15 | MONTHLY | 0.7 \r\n'
        'https://example.com/blog | | | ',
      );
      expect(entries.length, 3);
      expect(entries[0].url, 'https://example.com/');
      expect(entries[0].lastmod, isNull);
      expect(entries[0].changefreq, isNull);
      expect(entries[0].priority, isNull);
      expect(entries[1].lastmod, '2026-01-15');
      expect(entries[1].changefreq, 'monthly');
      expect(entries[1].priority, 0.7);
      expect(entries[2].changefreq, isNull);
      expect(entries[2].priority, isNull);

      final xml = generateSitemapXml(
        'https://example.com/ | 2026-01-15 | weekly | 0.8',
      );
      expect(xml, contains('<?xml version="1.0" encoding="UTF-8"?>'));
      expect(
        xml,
        contains(
          '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">',
        ),
      );
      expect(xml, contains('<loc>https://example.com/</loc>'));
      expect(xml, contains('<lastmod>2026-01-15</lastmod>'));
      expect(xml, contains('<changefreq>weekly</changefreq>'));
      expect(xml, contains('<priority>0.8</priority>'));
      expect(xml, endsWith('</urlset>'));

      final queryXml = generateSitemapXml(
        'https://example.com/search?a=1&b=2 | | daily |',
      );
      expect(
        queryXml,
        contains('<loc>https://example.com/search?a=1&amp;b=2</loc>'),
      );
      expect(queryXml, contains('<changefreq>daily</changefreq>'));
      expect(queryXml, isNot(contains('<lastmod>')));
      expect(queryXml, isNot(contains('<priority>')));

      expect(
        generateSitemapXml('https://example.com/ | | | 1'),
        contains('<priority>1.0</priority>'),
      );
      expect(
        generateSitemapXml('https://example.com/ | | | 0'),
        contains('<priority>0.0</priority>'),
      );
      expect(
        generateSitemapXml('https://example.com/ | | | 0.25'),
        contains('<priority>0.25</priority>'),
      );
      final multiple = generateSitemapXml(
        'https://a.example/\nhttps://b.example/',
      );
      expect(RegExp('<url>').allMatches(multiple).length, 2);
      expect(
        escapeSitemapXml('<tag a="x">&\''),
        '&lt;tag a=&quot;x&quot;&gt;&amp;&apos;',
      );
    });

    test('validates sitemap URL entries', () {
      expect(parseSitemapLines(''), isEmpty);
      expect(parseSitemapLines(' \n\n '), isEmpty);
      expect(() => generateSitemapXml(''), throwsArgumentError);
      expect(() => parseSitemapLines('example.com'), throwsFormatException);
      expect(
        () => parseSitemapLines('ftp://example.com/file'),
        throwsFormatException,
      );
      expect(() => parseSitemapLines('https://'), throwsFormatException);
      expect(
        () => parseSitemapLines('https://example.com/a b'),
        throwsFormatException,
      );
      expect(
        () => parseSitemapLines('https://example.com/ | not-a-date'),
        throwsFormatException,
      );
      expect(
        () => parseSitemapLines('https://example.com/ | | sometimes'),
        throwsFormatException,
      );
      expect(
        () => parseSitemapLines('https://example.com/ | | weekly | 1.2'),
        throwsFormatException,
      );
      expect(
        () => parseSitemapLines('https://example.com/ | | weekly | -0.1'),
        throwsFormatException,
      );
      expect(
        () => parseSitemapLines('https://example.com/ | | weekly | abc'),
        throwsFormatException,
      );
      expect(
        () => parseSitemapLines('https://example.com/ | | weekly | 0.5 | x'),
        throwsFormatException,
      );
      expect(() => parseSitemapLines(' | | | '), throwsFormatException);
    });
  });

  group('Base36 Encoder/Decoder', () {
    test('encodes and decodes integers and bytes', () {
      expect(base36Alphabet.length, 36);
      expect(base36EncodeBigInt(BigInt.zero), '0');
      expect(base36EncodeBigInt(BigInt.from(35)), 'z');
      expect(base36EncodeBigInt(BigInt.from(36)), '10');
      expect(base36EncodeBigInt(BigInt.from(1295)), 'zz');
      expect(base36EncodeBigInt(BigInt.from(1296)), '100');
      expect(base36EncodeBigInt(BigInt.from(123456789)), '21i3v9');
      expect(base36DecodeBigInt('0'), BigInt.zero);
      expect(base36DecodeBigInt('Z'), BigInt.from(35));
      expect(base36DecodeBigInt(' 10 '), BigInt.from(36));
      expect(base36DecodeBigInt('21I3V9'), BigInt.from(123456789));
      final huge = BigInt.parse('123456789012345678901234567890');
      expect(base36DecodeBigInt(base36EncodeBigInt(huge)), huge);

      expect(base36Encode(utf8.encode('Hello')), '3yud78mn');
      expect(base36Encode(utf8.encode('Hello world')), 'azw5bz2xp6xr4cpk4');
      expect(base36Encode(utf8.encode('AB')), 'cw2');
      expect(base36Encode(const []), '');
      expect(base36Encode([0, 0, 1]), '001');
      expect(base36Encode([255]), '73');
      expect(utf8.decode(base36Decode('3yud78mn')), 'Hello');
      expect(utf8.decode(base36Decode('AZW5BZ2XP6XR4CPK4')), 'Hello world');
      expect(base36Decode('001'), [0, 0, 1]);
      expect(base36Decode('73'), [255]);
      expect(base36Decode(''), isEmpty);
      expect(base36Decode('   '), isEmpty);
      final binary = Uint8List.fromList([0, 1, 2, 127, 128, 255]);
      expect(base36Decode(base36Encode(binary)), orderedEquals(binary));
      expect(base36Decode('00'), [0, 0]);
    });

    test('rejects invalid Base36 input', () {
      expect(() => base36EncodeBigInt(BigInt.from(-1)), throwsArgumentError);
      expect(() => base36DecodeBigInt(''), throwsFormatException);
      expect(() => base36DecodeBigInt('   '), throwsFormatException);
      expect(() => base36DecodeBigInt('abc!'), throwsFormatException);
      expect(() => base36DecodeBigInt('hello@'), throwsFormatException);
      expect(() => base36Decode('xyz!'), throwsFormatException);
      expect(() => base36Decode('_'), throwsFormatException);
    });
  });

  group('Image Gaussian Blur', () {
    test('blurs impulse symmetrically while preserving alpha', () {
      final source = img.Image(width: 5, height: 5, numChannels: 4);
      for (var y = 0; y < 5; y++) {
        for (var x = 0; x < 5; x++) {
          source.setPixelRgba(x, y, 0, 0, 0, 255);
        }
      }
      source.setPixelRgba(2, 2, 255, 255, 255, 123);
      final blurred = ImageGaussianBlur.apply(source, radius: 1);
      final center = blurred.getPixel(2, 2).r.toInt();
      expect(center, lessThan(255));
      expect(center, greaterThan(0));
      expect(blurred.getPixel(1, 2).r.toInt(), greaterThan(0));
      expect(blurred.getPixel(3, 2).r.toInt(), greaterThan(0));
      expect(
        blurred.getPixel(1, 2).r.toInt(),
        blurred.getPixel(3, 2).r.toInt(),
      );
      expect(
        blurred.getPixel(2, 1).r.toInt(),
        blurred.getPixel(2, 3).r.toInt(),
      );
      expect(center, greaterThanOrEqualTo(blurred.getPixel(1, 2).r.toInt()));
      expect(blurred.getPixel(2, 2).a.toInt(), 123);
      expect(blurred.getPixel(1, 2).a.toInt(), 255);
      expect(source.getPixel(2, 2).r.toInt(), 255);

      final constant = img.Image(width: 3, height: 2, numChannels: 4);
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 3; x++) {
          constant.setPixelRgba(x, y, 1, 2, 3, 128);
        }
      }
      final flat = ImageGaussianBlur.apply(constant, radius: 3);
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 3; x++) {
          expect(flat.getPixel(x, y).r.toInt(), 1);
          expect(flat.getPixel(x, y).g.toInt(), 2);
          expect(flat.getPixel(x, y).b.toInt(), 3);
          expect(flat.getPixel(x, y).a.toInt(), 128);
        }
      }
      expect(
        ImageGaussianBlur.apply(constant, radius: 20).getPixel(0, 0).r.toInt(),
        1,
      );
      expect(
        () => ImageGaussianBlur.apply(source, radius: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageGaussianBlur.apply(source, radius: 21),
        throwsArgumentError,
      );
    });

    test('encodes blurred images and validates options', () {
      final source = img.Image(width: 3, height: 3, numChannels: 4);
      for (var y = 0; y < 3; y++) {
        for (var x = 0; x < 3; x++) {
          source.setPixelRgba(x, y, 255, 255, 255, 128);
        }
      }
      source.setPixelRgba(1, 1, 0, 0, 0, 255);
      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final pngOut = ImageGaussianBlur.applyBytes(pngBytes, radius: 1);
      final decodedPng = img.decodePng(pngOut)!;
      expect(decodedPng.width, 3);
      expect(decodedPng.height, 3);
      expect(decodedPng.getPixel(1, 1).r.toInt(), greaterThan(0));
      expect(decodedPng.getPixel(1, 1).r.toInt(), lessThan(255));
      expect(decodedPng.getPixel(1, 1).a.toInt(), 255);

      final jpgOut = ImageGaussianBlur.applyBytes(
        pngBytes,
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      final decodedJpg = img.decodeJpg(jpgOut)!;
      expect(decodedJpg.width, 3);
      expect(decodedJpg.height, 3);

      expect(
        () => ImageGaussianBlur.applyBytes(pngBytes, radius: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageGaussianBlur.applyBytes(pngBytes, radius: 21),
        throwsArgumentError,
      );
      expect(
        () => ImageGaussianBlur.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageGaussianBlur.applyBytes(pngBytes, outputFormat: 'bmp'),
        throwsArgumentError,
      );
      expect(
        () => ImageGaussianBlur.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageGaussianBlur.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Recovery Code Generator', () {
    test('generates unique grouped recovery codes', () {
      expect(recoveryCodeAlphabet.length, 32);
      expect(recoveryCodeAlphabet.contains('0'), isFalse);
      expect(recoveryCodeAlphabet.contains('1'), isFalse);
      expect(recoveryCodeAlphabet.contains('I'), isFalse);
      expect(recoveryCodeAlphabet.contains('O'), isFalse);
      const options = RecoveryCodeOptions(
        count: 8,
        groups: 4,
        groupLength: 4,
        separator: '-',
      );
      options.validate();
      final codes = generateRecoveryCodes(
        options: options,
        random: math.Random(42),
      );
      final repeat = generateRecoveryCodes(
        options: options,
        random: math.Random(42),
      );
      expect(codes, orderedEquals(repeat));
      expect(codes.length, 8);
      expect(codes.toSet().length, 8);
      final pattern = RegExp(r'^[A-HJ-NP-Z2-9]{4}(-[A-HJ-NP-Z2-9]{4}){3}$');
      for (final code in codes) {
        expect(pattern.hasMatch(code), isTrue);
        expect(code.contains('0'), isFalse);
        expect(code.contains('1'), isFalse);
        expect(code.contains('I'), isFalse);
        expect(code.contains('O'), isFalse);
      }
      final spaced = generateRecoveryCode(
        groups: 2,
        groupLength: 3,
        separator: ' ',
        random: math.Random(7),
      );
      expect(spaced.split(' ').length, 2);
      expect(spaced.replaceAll(' ', '').length, 6);
      final noSeparator = generateRecoveryCode(
        groups: 2,
        groupLength: 2,
        separator: '',
        random: math.Random(1),
      );
      expect(noSeparator.length, 4);
      expect(formatRecoveryCodes(codes), codes.join('\n'));
      final single = generateRecoveryCodes(
        options: const RecoveryCodeOptions(
          count: 1,
          groups: 1,
          groupLength: 2,
          separator: '.',
        ),
        random: math.Random(5),
      );
      expect(single.length, 1);
      expect(single.single.length, 2);
      expect(single.single.contains('.'), isFalse);
    });

    test('validates recovery code options', () {
      expect(
        () => RecoveryCodeOptions(count: 0).validate(),
        throwsArgumentError,
      );
      expect(
        () => RecoveryCodeOptions(count: 51).validate(),
        throwsArgumentError,
      );
      expect(
        () => RecoveryCodeOptions(groups: 0).validate(),
        throwsArgumentError,
      );
      expect(
        () => RecoveryCodeOptions(groups: 9).validate(),
        throwsArgumentError,
      );
      expect(
        () => RecoveryCodeOptions(groupLength: 1).validate(),
        throwsArgumentError,
      );
      expect(
        () => RecoveryCodeOptions(groupLength: 9).validate(),
        throwsArgumentError,
      );
      expect(
        () => RecoveryCodeOptions(separator: '----').validate(),
        throwsArgumentError,
      );
      expect(() => generateRecoveryCode(groups: 0), throwsArgumentError);
      expect(() => generateRecoveryCode(groupLength: 9), throwsArgumentError);
    });
  });

  group('CSS Keyframes Generator', () {
    test('builds animation and keyframes CSS', () {
      final defaultCss = buildKeyframeCss(const KeyframeOptions());
      expect(
        defaultCss,
        '.fadeIn {\n'
        '  animation: fadeIn 1s ease 1 normal forwards;\n'
        '}\n'
        '\n'
        '@keyframes fadeIn {\n'
        '  from {\n'
        '    opacity: 0;\n'
        '  }\n'
        '  to {\n'
        '    opacity: 1;\n'
        '  }\n'
        '}',
      );
      final custom = buildKeyframeCss(
        const KeyframeOptions(
          name: 'slide',
          durationSeconds: 0.75,
          timingFunction: 'linear',
          iterations: 'infinite',
          direction: 'alternate',
          fillMode: 'both',
          startOpacity: 0.2,
          endOpacity: 1,
          startTranslateX: 12,
          endTranslateX: 0,
          startTranslateY: -8,
          endTranslateY: 24,
          startScale: 0.5,
          endScale: 1.5,
          startRotate: -45,
          endRotate: 90,
        ),
      );
      expect(custom, contains('.slide {'));
      expect(
        custom,
        contains('animation: slide 0.75s linear infinite alternate both;'),
      );
      expect(
        custom,
        contains(
          '  from {\n'
          '    opacity: 0.2;\n'
          '    transform: translate(12px, -8px) scale(0.5) rotate(-45deg);\n'
          '  }',
        ),
      );
      expect(
        custom,
        contains(
          '  to {\n'
          '    opacity: 1;\n'
          '    transform: translate(0px, 24px) scale(1.5) rotate(90deg);\n'
          '  }',
        ),
      );
      expect(keyframePresets.length, 9);
      final spinCss = buildKeyframeCss(
        keyframePresets.firstWhere((preset) => preset.id == 'spin').options,
      );
      expect(
        spinCss,
        contains('animation: spin 1s linear infinite normal none;'),
      );
      expect(
        spinCss,
        contains(
          '  from {\n'
          '    opacity: 1;\n'
          '  }\n'
          '  to {\n'
          '    opacity: 1;\n'
          '    transform: rotate(360deg);\n'
          '  }',
        ),
      );
    });

    test('validates keyframe options', () {
      expect(
        () => validateKeyframeOptions(const KeyframeOptions()),
        returnsNormally,
      );
      expect(
        () => validateKeyframeOptions(
          const KeyframeOptions(iterations: 'infinite'),
        ),
        returnsNormally,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(name: '')),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(name: '1bad')),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(name: 'bad name')),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(durationSeconds: 0.04)),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(durationSeconds: 60.1)),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(
          const KeyframeOptions(durationSeconds: double.nan),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(timingFunction: 'bounce')),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(iterations: '0')),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(iterations: '101')),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(iterations: 'abc')),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(direction: 'sideways')),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(fillMode: 'auto')),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(startOpacity: -0.1)),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(endOpacity: 1.1)),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(startOpacity: double.nan)),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(startTranslateX: 1001)),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(endTranslateY: -1001)),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(
          const KeyframeOptions(startTranslateX: double.nan),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(startScale: 0.04)),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(endScale: 5.1)),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(startScale: double.nan)),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(startRotate: 3601)),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(endRotate: -3601)),
        throwsArgumentError,
      );
      expect(
        () => buildKeyframeCss(const KeyframeOptions(startRotate: double.nan)),
        throwsArgumentError,
      );
    });
  });

  group('Smart Quotes Converter', () {
    test('converts straight punctuation to smart typography', () {
      expect(smartenTypography(''), '');
      expect(smartenTypography('"Hello," she said.'), '“Hello,” she said.');
      expect(smartenTypography("It's John's book."), 'It’s John’s book.');
      expect(smartenTypography("She said, 'hello'."), 'She said, ‘hello’.');
      expect(smartenTypography('Wait... really?'), 'Wait… really?');
      expect(smartenTypography('a -- b --- c'), 'a – b — c');
      expect(smartenTypography("'90s"), '’90s');
      expect(smartenTypography('("quoted")'), '(“quoted”)');
      expect(smartenTypography('"Hello"', smartQuotes: false), '"Hello"');
      expect(
        smartenTypography('a... b -- c', ellipsis: false, smartDashes: false),
        'a... b -- c',
      );
      expect(smartenTypography('a... b -- c', smartQuotes: false), 'a… b – c');
    });

    test('straightens typography back to ASCII', () {
      expect(straightenTypography(''), '');
      expect(
        straightenTypography('“Hello,” she said — it’s fine…'),
        '"Hello," she said --- it\'s fine...',
      );
      expect(straightenTypography('‘a’ – b'), "'a' -- b");
      expect(straightenTypography('„x‟ ‛y‚'), '"x" \'y\'');
      final sample = '"Hello," she said -- it\'s a fine day...';
      expect(straightenTypography(smartenTypography(sample)), sample);
    });
  });

  group('Image Solarize', () {
    test('inverts channel values at or above threshold', () {
      final source = img.Image(width: 2, height: 1, numChannels: 4);
      source.setPixelRgba(0, 0, 127, 128, 200, 99);
      source.setPixelRgba(1, 0, 0, 255, 255, 200);
      final solarized = ImageSolarize.apply(source, threshold: 128);
      expect(solarized.getPixel(0, 0).r.toInt(), 127);
      expect(solarized.getPixel(0, 0).g.toInt(), 127);
      expect(solarized.getPixel(0, 0).b.toInt(), 55);
      expect(solarized.getPixel(0, 0).a.toInt(), 99);
      expect(solarized.getPixel(1, 0).r.toInt(), 0);
      expect(solarized.getPixel(1, 0).g.toInt(), 0);
      expect(solarized.getPixel(1, 0).b.toInt(), 0);
      expect(solarized.getPixel(1, 0).a.toInt(), 200);
      expect(source.getPixel(0, 0).g.toInt(), 128);

      final invertedAll = ImageSolarize.apply(source, threshold: 0);
      expect(invertedAll.getPixel(0, 0).r.toInt(), 128);
      expect(invertedAll.getPixel(1, 0).r.toInt(), 255);
      expect(invertedAll.getPixel(1, 0).g.toInt(), 0);
      final highThreshold = ImageSolarize.apply(source, threshold: 255);
      expect(highThreshold.getPixel(0, 0).b.toInt(), 200);
      expect(highThreshold.getPixel(1, 0).g.toInt(), 0);

      expect(
        () => ImageSolarize.apply(source, threshold: -1),
        throwsArgumentError,
      );
      expect(
        () => ImageSolarize.apply(source, threshold: 256),
        throwsArgumentError,
      );
    });

    test('encodes solarized images and validates options', () {
      final source = img.Image(width: 2, height: 2, numChannels: 4);
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 2; x++) {
          source.setPixelRgba(x, y, 200, 50, 255, 128);
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final pngOut = ImageSolarize.applyBytes(pngBytes);
      final decoded = img.decodePng(pngOut)!;
      expect(decoded.getPixel(0, 0).r.toInt(), 55);
      expect(decoded.getPixel(0, 0).g.toInt(), 50);
      expect(decoded.getPixel(0, 0).b.toInt(), 0);
      expect(decoded.getPixel(0, 0).a.toInt(), 128);

      final jpgOut = ImageSolarize.applyBytes(
        pngBytes,
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      final decodedJpg = img.decodeJpg(jpgOut)!;
      expect(decodedJpg.width, 2);
      expect(decodedJpg.height, 2);

      expect(
        () => ImageSolarize.applyBytes(pngBytes, threshold: -1),
        throwsArgumentError,
      );
      expect(
        () => ImageSolarize.applyBytes(pngBytes, threshold: 256),
        throwsArgumentError,
      );
      expect(
        () => ImageSolarize.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageSolarize.applyBytes(pngBytes, outputFormat: 'bmp'),
        throwsArgumentError,
      );
      expect(
        () => ImageSolarize.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageSolarize.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Flow Rate Converter', () {
    test('converts flow rates across units', () {
      expect(flowConversionUnits.length, 9);
      expect(
        convertFlow(value: 1, fromUnitId: 'm3s', toUnitId: 'ls'),
        closeTo(1000, 1e-9),
      );
      expect(
        convertFlow(value: 1, fromUnitId: 'm3s', toUnitId: 'lmin'),
        closeTo(60000, 1e-9),
      );
      expect(
        convertFlow(value: 1, fromUnitId: 'm3s', toUnitId: 'm3h'),
        closeTo(3600, 1e-9),
      );
      expect(
        convertFlow(value: 1, fromUnitId: 'm3s', toUnitId: 'lh'),
        closeTo(3600000, 1e-6),
      );
      expect(
        convertFlow(value: 1, fromUnitId: 'lmin', toUnitId: 'lh'),
        closeTo(60, 1e-9),
      );
      expect(
        convertFlow(value: 1, fromUnitId: 'lh', toUnitId: 'lmin'),
        closeTo(1 / 60, 1e-9),
      );
      expect(
        convertFlow(value: 1, fromUnitId: 'm3h', toUnitId: 'lmin'),
        closeTo(1000 / 60, 1e-9),
      );
      expect(
        convertFlow(value: 1, fromUnitId: 'lmin', toUnitId: 'm3h'),
        closeTo(0.06, 1e-9),
      );
      expect(
        convertFlow(value: 1, fromUnitId: 'cfs', toUnitId: 'cfm'),
        closeTo(60, 1e-9),
      );
      expect(
        convertFlow(value: 1, fromUnitId: 'cfm', toUnitId: 'lmin'),
        closeTo(28.316846592, 1e-6),
      );
      expect(
        convertFlow(value: 1, fromUnitId: 'gpm', toUnitId: 'lmin'),
        closeTo(3.785411784, 1e-6),
      );
      expect(
        convertFlow(value: 1, fromUnitId: 'gpm', toUnitId: 'gph'),
        closeTo(60, 1e-9),
      );
      expect(
        convertFlow(value: 1, fromUnitId: 'gpm', toUnitId: 'cfm'),
        closeTo(3.785411784 / 28.316846592, 1e-9),
      );
      expect(
        convertFlow(value: 1, fromUnitId: 'lmin', toUnitId: 'gpm'),
        closeTo(1 / 3.785411784, 1e-9),
      );
      expect(
        convertFlow(value: 60, fromUnitId: 'lmin', toUnitId: 'ls'),
        closeTo(1, 1e-9),
      );
      expect(
        convertFlow(value: -2, fromUnitId: 'ls', toUnitId: 'lmin'),
        closeTo(-120, 1e-9),
      );
      expect(convertFlow(value: 0, fromUnitId: 'm3s', toUnitId: 'lmin'), 0);
      expect(
        () => convertFlow(
          value: double.nan,
          fromUnitId: 'lmin',
          toUnitId: 'lmin',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertFlow(
          value: double.infinity,
          fromUnitId: 'lmin',
          toUnitId: 'lmin',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertFlow(value: 1, fromUnitId: 'nope', toUnitId: 'lmin'),
        throwsArgumentError,
      );
      expect(
        () => convertFlow(value: 1, fromUnitId: 'lmin', toUnitId: 'nope'),
        throwsArgumentError,
      );
    });

    test('formats flow rate values', () {
      expect(formatFlowValue(0), '0');
      expect(formatFlowValue(-0.0), '0');
      expect(formatFlowValue(1), '1');
      expect(formatFlowValue(-1.5), '-1.5');
      expect(formatFlowValue(12.34567), '12.3457');
      expect(formatFlowValue(0.0001), '0.0001');
      expect(formatFlowValue(0.00001), '1e-5');
      expect(formatFlowValue(2.5e-5), '2.5e-5');
      expect(formatFlowValue(1e12), '1e+12');
      expect(formatFlowValue(2.5e12), '2.5e+12');
      expect(formatFlowValue(1 / 3), '0.3333');
      expect(formatFlowValue(double.nan), '');
      expect(formatFlowValue(double.infinity), '');
    });
  });

  group('Security Headers Generator', () {
    test('builds recommended and custom security headers', () {
      const defaults = SecurityHeadersOptions();
      expect(
        buildSecurityHeaders(defaults),
        'Strict-Transport-Security: max-age=31536000; includeSubDomains\n'
        'X-Frame-Options: DENY\n'
        'X-Content-Type-Options: nosniff\n'
        'Referrer-Policy: strict-origin-when-cross-origin\n'
        'Permissions-Policy: geolocation=(), camera=(), microphone=()',
      );
      expect(buildSecurityHeaderLines(defaults).length, 5);

      final custom = buildSecurityHeaders(
        const SecurityHeadersOptions(
          hstsMaxAge: 63072000,
          hstsIncludeSubDomains: true,
          hstsPreload: true,
          xFrameOptions: 'SAMEORIGIN',
          noSniff: false,
          referrerPolicy: 'no-referrer',
          disableGeolocation: false,
          disableCamera: true,
          disableMicrophone: false,
          disablePayment: true,
          disableUsb: true,
        ),
      );
      expect(
        custom,
        contains(
          'Strict-Transport-Security: max-age=63072000; includeSubDomains; preload',
        ),
      );
      expect(custom, contains('X-Frame-Options: SAMEORIGIN'));
      expect(custom, isNot(contains('X-Content-Type-Options')));
      expect(custom, contains('Referrer-Policy: no-referrer'));
      expect(
        custom,
        contains('Permissions-Policy: camera=(), payment=(), usb=()'),
      );

      final minimal = buildSecurityHeaders(
        const SecurityHeadersOptions(
          hstsMaxAge: 0,
          hstsIncludeSubDomains: false,
          hstsPreload: false,
          xFrameOptions: 'omit',
          noSniff: false,
          referrerPolicy: 'omit',
          disableGeolocation: false,
          disableCamera: false,
          disableMicrophone: false,
          disablePayment: false,
          disableUsb: false,
        ),
      );
      expect(minimal, 'Strict-Transport-Security: max-age=0');
      final disabledHsts = buildSecurityHeaders(
        const SecurityHeadersOptions(
          hstsMaxAge: 0,
          hstsIncludeSubDomains: true,
          hstsPreload: true,
          xFrameOptions: 'omit',
          noSniff: false,
          referrerPolicy: 'omit',
          disableGeolocation: false,
          disableCamera: false,
          disableMicrophone: false,
          disablePayment: false,
          disableUsb: false,
        ),
      );
      expect(disabledHsts, 'Strict-Transport-Security: max-age=0');
      expect(formatHstsAge(0), 'Disabled (0)');
      expect(formatHstsAge(31536000), '1 year (31536000)');
    });

    test('validates security header options', () {
      expect(
        () =>
            buildSecurityHeaders(const SecurityHeadersOptions(hstsMaxAge: -1)),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityHeaders(
          const SecurityHeadersOptions(hstsMaxAge: 63072001),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityHeaders(
          const SecurityHeadersOptions(xFrameOptions: 'ALLOWALL'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityHeaders(
          const SecurityHeadersOptions(referrerPolicy: 'bogus'),
        ),
        throwsArgumentError,
      );
    });
  });

  group('Text Repeater', () {
    test('repeats text with selectable separators', () {
      expect(repeatText('a', times: 1), 'a');
      expect(repeatText('a', times: 3), 'a\na\na');
      expect(repeatText('Hi', times: 3, separator: ', '), 'Hi, Hi, Hi');
      expect(repeatText('x', times: 2, separator: ''), 'xx');
      expect(repeatText('', times: 5), '');
      expect(repeatText('  ', times: 2, separator: '|'), '  |  ');
      expect(repeatText('line', times: 1, separator: '\n'), 'line');
      expect(textRepeaterSeparators['newline'], '\n');
      expect(textRepeaterSeparators['space'], ' ');
      expect(textRepeaterSeparatorLabels['pipe'], 'Pipe with spaces');
      expect(() => repeatText('a', times: 0), throwsArgumentError);
      expect(() => repeatText('a', times: 10001), throwsArgumentError);
      final large = List<String>.filled(600, 'x').join();
      expect(() => repeatText(large, times: 10000), throwsArgumentError);
    });

    test('preserves multiline input and custom separators', () {
      expect(
        repeatText('a\nb', times: 2, separator: '\n---\n'),
        'a\nb\n---\na\nb',
      );
      expect(
        repeatText('one', times: 4, separator: ' | '),
        'one | one | one | one',
      );
    });
  });

  group('Image Color Quantizer', () {
    test('reduces image colors while preserving alpha', () {
      final source = img.Image(width: 4, height: 1, numChannels: 4);
      source.setPixelRgba(0, 0, 255, 0, 0, 255);
      source.setPixelRgba(1, 0, 0, 255, 0, 128);
      source.setPixelRgba(2, 0, 0, 0, 255, 64);
      source.setPixelRgba(3, 0, 255, 255, 255, 200);
      final quantized = ImageColorQuantizer.apply(source, colors: 2);
      final uniqueRgb = <String>{};
      for (var x = 0; x < 4; x++) {
        final pixel = quantized.getPixel(x, 0);
        uniqueRgb.add(
          '${pixel.r.toInt()},${pixel.g.toInt()},${pixel.b.toInt()}',
        );
        expect(pixel.a.toInt(), source.getPixel(x, 0).a.toInt());
      }
      expect(uniqueRgb.length, lessThanOrEqualTo(2));
      expect(uniqueRgb.length, greaterThanOrEqualTo(1));
      expect(source.getPixel(0, 0).r.toInt(), 255);
      expect(ColorQuantizeDither.values.length, 4);
      expect(ColorQuantizeDither.atkinson.label, 'Atkinson');
      expect(ColorQuantizeDither.floydSteinberg.label, 'Floyd–Steinberg');

      final dithered = ImageColorQuantizer.apply(
        source,
        colors: 2,
        dither: ColorQuantizeDither.floydSteinberg,
      );
      final ditheredColors = <String>{};
      for (var x = 0; x < 4; x++) {
        final pixel = dithered.getPixel(x, 0);
        ditheredColors.add(
          '${pixel.r.toInt()},${pixel.g.toInt()},${pixel.b.toInt()}',
        );
        expect(pixel.a.toInt(), source.getPixel(x, 0).a.toInt());
      }
      expect(ditheredColors.length, lessThanOrEqualTo(2));
      expect(
        () => ImageColorQuantizer.apply(source, colors: 1),
        throwsArgumentError,
      );
      expect(
        () => ImageColorQuantizer.apply(source, colors: 257),
        throwsArgumentError,
      );
    });

    test('encodes quantized images and validates options', () {
      final source = img.Image(width: 2, height: 2, numChannels: 4);
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 2; x++) {
          source.setPixelRgba(x, y, x == 0 ? 255 : 0, y == 0 ? 0 : 255, 0, 128);
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final pngOut = ImageColorQuantizer.applyBytes(pngBytes, colors: 2);
      final decodedPng = img.decodePng(pngOut)!;
      expect(decodedPng.width, 2);
      expect(decodedPng.height, 2);
      expect(decodedPng.getPixel(0, 0).a.toInt(), 128);
      final jpgOut = ImageColorQuantizer.applyBytes(
        pngBytes,
        colors: 2,
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      final decodedJpg = img.decodeJpg(jpgOut)!;
      expect(decodedJpg.width, 2);
      expect(decodedJpg.height, 2);

      expect(
        () => ImageColorQuantizer.applyBytes(pngBytes, colors: 1),
        throwsArgumentError,
      );
      expect(
        () => ImageColorQuantizer.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageColorQuantizer.applyBytes(pngBytes, outputFormat: 'bmp'),
        throwsArgumentError,
      );
      expect(
        () => ImageColorQuantizer.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorQuantizer.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Density Converter', () {
    test('converts density values across units', () {
      expect(densityConversionUnits.length, 6);
      expect(
        convertDensity(value: 1, fromUnitId: 'gcm3', toUnitId: 'kgm3'),
        closeTo(1000, 1e-9),
      );
      expect(
        convertDensity(value: 1, fromUnitId: 'gcm3', toUnitId: 'kgl'),
        closeTo(1, 1e-9),
      );
      expect(
        convertDensity(value: 1, fromUnitId: 'gcm3', toUnitId: 'gl'),
        closeTo(1000, 1e-9),
      );
      expect(
        convertDensity(value: 1, fromUnitId: 'gcm3', toUnitId: 'lbft3'),
        closeTo(62.4279605761, 1e-6),
      );
      expect(
        convertDensity(value: 1, fromUnitId: 'gcm3', toUnitId: 'lbin3'),
        closeTo(0.036127292, 1e-9),
      );
      expect(
        convertDensity(value: 1, fromUnitId: 'lbft3', toUnitId: 'kgm3'),
        closeTo(16.01846337396014, 1e-9),
      );
      expect(
        convertDensity(value: 1, fromUnitId: 'lbin3', toUnitId: 'kgm3'),
        closeTo(27679.90471020312, 1e-6),
      );
      expect(
        convertDensity(value: 1, fromUnitId: 'kgm3', toUnitId: 'gl'),
        closeTo(1, 1e-9),
      );
      expect(
        convertDensity(value: 1, fromUnitId: 'gl', toUnitId: 'kgm3'),
        closeTo(1, 1e-9),
      );
      expect(
        convertDensity(value: 1, fromUnitId: 'kgl', toUnitId: 'gcm3'),
        closeTo(1, 1e-9),
      );
      expect(
        convertDensity(value: 2.5, fromUnitId: 'kgm3', toUnitId: 'kgm3'),
        closeTo(2.5, 1e-9),
      );
      expect(
        convertDensity(value: -4, fromUnitId: 'gcm3', toUnitId: 'kgm3'),
        closeTo(-4000, 1e-9),
      );
      expect(
        () => convertDensity(
          value: double.nan,
          fromUnitId: 'kgm3',
          toUnitId: 'gl',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertDensity(
          value: double.infinity,
          fromUnitId: 'kgm3',
          toUnitId: 'gl',
        ),
        throwsArgumentError,
      );
      expect(
        () => convertDensity(value: 1, fromUnitId: 'nope', toUnitId: 'gl'),
        throwsArgumentError,
      );
      expect(
        () => convertDensity(value: 1, fromUnitId: 'gl', toUnitId: 'nope'),
        throwsArgumentError,
      );
    });

    test('formats density values', () {
      expect(formatDensityValue(0), '0');
      expect(formatDensityValue(-0.0), '0');
      expect(formatDensityValue(1), '1');
      expect(formatDensityValue(-1.5), '-1.5');
      expect(formatDensityValue(12.34567), '12.3457');
      expect(formatDensityValue(0.0001), '0.0001');
      expect(formatDensityValue(0.00001), '1e-5');
      expect(formatDensityValue(2.5e-5), '2.5e-5');
      expect(formatDensityValue(1e12), '1e+12');
      expect(formatDensityValue(2.5e12), '2.5e+12');
      expect(formatDensityValue(1 / 3), '0.3333');
      expect(formatDensityValue(double.nan), '');
      expect(formatDensityValue(double.infinity), '');
    });
  });

  group('Docker Run Generator', () {
    test('builds docker run commands with options', () {
      expect(
        buildDockerRunCommand(const DockerRunOptions()),
        'docker run -d --restart unless-stopped nginx:latest',
      );
      final full = buildDockerRunCommand(
        const DockerRunOptions(
          image: 'postgres:16',
          name: 'db',
          ports: ['5432:5432', '127.0.0.1:8080:80', '[::1]:9090:90/udp'],
          volumes: ['./data:/var/lib/postgresql/data', 'pgdata:/var/lib/pg'],
          environment: ['POSTGRES_PASSWORD=secret', 'MESSAGE=hello world'],
          restartPolicy: 'always',
          detach: true,
          removeOnExit: true,
          interactive: true,
          privileged: true,
        ),
      );
      expect(
        full,
        "docker run -d -it --rm --privileged --name db --restart always "
        "-p 5432:5432 -p 127.0.0.1:8080:80 -p '[::1]:9090:90/udp' "
        "-v ./data:/var/lib/postgresql/data -v pgdata:/var/lib/pg "
        "-e POSTGRES_PASSWORD=secret -e 'MESSAGE=hello world' postgres:16",
      );
      expect(
        buildDockerRunCommand(
          const DockerRunOptions(
            image: 'alpine:3',
            restartPolicy: '',
            detach: false,
          ),
        ),
        'docker run alpine:3',
      );
      expect(
        buildDockerRunCommand(
          const DockerRunOptions(
            image: 'redis:7',
            restartPolicy: 'no',
            interactive: true,
          ),
        ),
        'docker run -d -it --restart no redis:7',
      );
      expect(
        buildDockerRunCommand(
          const DockerRunOptions(
            image: 'alpine:3',
            restartPolicy: '',
            environment: ["GREETING=it's fine"],
          ),
        ),
        "docker run -d -e 'GREETING=it'\\''s fine' alpine:3",
      );
      expect(dockerRestartPolicies, [
        '',
        'no',
        'always',
        'unless-stopped',
        'on-failure',
      ]);
    });

    test('validates docker run options', () {
      expect(
        () => buildDockerRunCommand(const DockerRunOptions(image: '')),
        throwsArgumentError,
      );
      expect(
        () => buildDockerRunCommand(const DockerRunOptions(image: 'bad image')),
        throwsArgumentError,
      );
      expect(
        () => buildDockerRunCommand(const DockerRunOptions(name: '-bad')),
        throwsArgumentError,
      );
      expect(
        () => buildDockerRunCommand(const DockerRunOptions(name: 'bad name')),
        throwsArgumentError,
      );
      expect(
        () => buildDockerRunCommand(
          const DockerRunOptions(restartPolicy: 'sometimes'),
        ),
        throwsArgumentError,
      );
      for (final port in const [
        '8080',
        '70000:80',
        '8080:70000',
        '80:80/sctp',
        ':80',
        '80:',
        'abc:80',
        '8080:80 foo',
        '[::1:8080:80',
      ]) {
        expect(
          () => buildDockerRunCommand(DockerRunOptions(ports: [port])),
          throwsArgumentError,
        );
      }
      for (final port in const [
        '8080:80',
        '80:80/udp',
        '127.0.0.1:8080:80',
        '[::1]:8080:80',
        '[::1]:80',
        '127.0.0.1:80',
      ]) {
        expect(
          () => buildDockerRunCommand(DockerRunOptions(ports: [port])),
          returnsNormally,
        );
      }
      for (final volume in const ['data', ':/data', 'data:', '']) {
        expect(
          () => buildDockerRunCommand(DockerRunOptions(volumes: [volume])),
          throwsArgumentError,
        );
      }
      for (final variable in const [
        'KEY',
        '=value',
        '1KEY=value',
        'BAD-KEY=value',
      ]) {
        expect(
          () =>
              buildDockerRunCommand(DockerRunOptions(environment: [variable])),
          throwsArgumentError,
        );
      }
      expect(
        () => buildDockerRunCommand(
          const DockerRunOptions(environment: ['KEY=']),
        ),
        returnsNormally,
      );
    });
  });

  group('Countdown Calculator', () {
    test('parses and formats countdown date/time values', () {
      expect(parseCountdownDateTime('2026-01-15'), DateTime(2026, 1, 15));
      expect(
        parseCountdownDateTime('2026-01-15 10:30:45'),
        DateTime(2026, 1, 15, 10, 30, 45),
      );
      expect(
        parseCountdownDateTime('2026-01-15T10:30'),
        DateTime(2026, 1, 15, 10, 30),
      );
      expect(
        parseCountdownDateTime(' 2026-12-31 23:59:59 '),
        DateTime(2026, 12, 31, 23, 59, 59),
      );
      expect(
        formatCountdownInput(DateTime(2026, 1, 5, 9, 7)),
        '2026-01-05 09:07',
      );
      expect(
        formatCountdownInput(DateTime(2026, 12, 31, 23, 59)),
        '2026-12-31 23:59',
      );
      for (final invalid in const [
        '',
        '2026/01/15',
        '2026-02-30',
        '2026-13-01',
        '2026-01-01 24:00',
        '2026-01-01 12:60',
        '2026-01-01 12:00:60',
        '2026-01-01T12:00:00Z',
        '0000-01-01',
      ]) {
        expect(() => parseCountdownDateTime(invalid), throwsFormatException);
      }
    });

    test('computes future, past, and zero countdowns', () {
      final from = DateTime(2026, 1, 1, 12, 0, 0);
      final future = countdownBetween(
        DateTime(2026, 1, 11, 17, 30, 45),
        from: from,
      );
      expect(future.isPast, isFalse);
      expect(future.statusLabel, 'Future');
      expect(future.totalDays, 10);
      expect(future.weeks, 1);
      expect(future.remainingDays, 3);
      expect(future.hours, 5);
      expect(future.minutes, 30);
      expect(future.seconds, 45);
      expect(future.totalHours, 245);
      expect(future.totalMinutes, 14730);
      expect(future.totalSeconds, 883845);

      final past = countdownBetween(
        DateTime(2025, 12, 22, 6, 29, 15),
        from: from,
      );
      expect(past.isPast, isTrue);
      expect(past.statusLabel, 'Past');
      expect(past.totalDays, 10);
      expect(past.weeks, 1);
      expect(past.remainingDays, 3);
      expect(past.hours, 5);
      expect(past.minutes, 30);
      expect(past.seconds, 45);
      expect(past.totalHours, 245);

      final zero = countdownBetween(from, from: from);
      expect(zero.isPast, isFalse);
      expect(zero.statusLabel, 'Now');
      expect(zero.totalSeconds, 0);
      expect(zero.totalDays, 0);
      expect(zero.hours, 0);

      final subDay = countdownBetween(
        from.add(const Duration(seconds: 90)),
        from: from,
      );
      expect(subDay.totalDays, 0);
      expect(subDay.weeks, 0);
      expect(subDay.remainingDays, 0);
      expect(subDay.hours, 0);
      expect(subDay.minutes, 1);
      expect(subDay.seconds, 30);
      expect(subDay.totalSeconds, 90);
    });
  });

  group('CORS Header Generator', () {
    test('builds CORS headers for default and custom options', () {
      expect(
        buildCorsHeaders(const CorsOptions()),
        'Access-Control-Allow-Origin: https://example.com\n'
        'Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS\n'
        'Access-Control-Allow-Headers: Content-Type, Authorization\n'
        'Access-Control-Allow-Credentials: true\n'
        'Access-Control-Max-Age: 86400\n'
        'Vary: Origin',
      );
      expect(buildCorsHeaderLines(const CorsOptions()).length, 6);

      final wildcard = buildCorsHeaders(
        const CorsOptions(
          allowOrigin: '*',
          allowMethods: ['get', 'HEAD', 'GET'],
          allowHeaders: ['Content-Type'],
          exposeHeaders: ['X-Request-Id'],
          allowCredentials: false,
          maxAgeSeconds: 0,
          varyOrigin: true,
        ),
      );
      expect(
        wildcard,
        'Access-Control-Allow-Origin: *\n'
        'Access-Control-Allow-Methods: GET, HEAD\n'
        'Access-Control-Allow-Headers: Content-Type\n'
        'Access-Control-Expose-Headers: X-Request-Id',
      );
      expect(wildcard, isNot(contains('Allow-Credentials')));
      expect(wildcard, isNot(contains('Max-Age')));
      expect(wildcard, isNot(contains('Vary')));

      final minimal = buildCorsHeaders(
        const CorsOptions(
          allowOrigin: 'https://app.example',
          allowMethods: ['OPTIONS'],
          allowHeaders: [],
          exposeHeaders: [],
          allowCredentials: false,
          maxAgeSeconds: 600,
          varyOrigin: false,
        ),
      );
      expect(
        minimal,
        'Access-Control-Allow-Origin: https://app.example\n'
        'Access-Control-Allow-Methods: OPTIONS\n'
        'Access-Control-Max-Age: 600',
      );
      expect(parseCorsHeaderList(' Content-Type, Authorization\nX-Trace ,, '), [
        'Content-Type',
        'Authorization',
        'X-Trace',
      ]);
      expect(parseCorsHeaderList(''), isEmpty);
      expect(corsHttpMethods.length, 7);
    });

    test('validates CORS header options', () {
      expect(
        () => buildCorsHeaders(
          const CorsOptions(allowOrigin: '*', allowCredentials: true),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildCorsHeaders(const CorsOptions(allowOrigin: '')),
        throwsArgumentError,
      );
      expect(
        () =>
            buildCorsHeaders(const CorsOptions(allowOrigin: 'https://a b.com')),
        throwsArgumentError,
      );
      expect(
        () => buildCorsHeaders(const CorsOptions(allowMethods: [])),
        throwsArgumentError,
      );
      expect(
        () => buildCorsHeaders(const CorsOptions(allowMethods: ['FETCH'])),
        throwsArgumentError,
      );
      expect(
        () => buildCorsHeaders(const CorsOptions(allowHeaders: ['Bad Header'])),
        throwsArgumentError,
      );
      expect(
        () => buildCorsHeaders(const CorsOptions(allowHeaders: ['Bad,Header'])),
        throwsArgumentError,
      );
      expect(
        () =>
            buildCorsHeaders(const CorsOptions(exposeHeaders: ['Bad:Header'])),
        throwsArgumentError,
      );
      expect(
        () => buildCorsHeaders(const CorsOptions(exposeHeaders: [''])),
        throwsArgumentError,
      );
      expect(
        () => buildCorsHeaders(const CorsOptions(maxAgeSeconds: -1)),
        throwsArgumentError,
      );
      expect(
        () => buildCorsHeaders(const CorsOptions(maxAgeSeconds: 31536001)),
        throwsArgumentError,
      );
    });
  });

  group('Image Channel Swap', () {
    test('reorders RGB channels and preserves alpha', () {
      final source = img.Image(width: 1, height: 1, numChannels: 4);
      source.setPixelRgba(0, 0, 10, 20, 30, 77);
      final bgr = ImageChannelSwap.apply(source);
      expect(bgr.getPixel(0, 0).r.toInt(), 30);
      expect(bgr.getPixel(0, 0).g.toInt(), 20);
      expect(bgr.getPixel(0, 0).b.toInt(), 10);
      expect(bgr.getPixel(0, 0).a.toInt(), 77);
      expect(source.getPixel(0, 0).r.toInt(), 10);

      final rgb = ImageChannelSwap.apply(source, order: 'RGB');
      expect(rgb.getPixel(0, 0).r.toInt(), 10);
      expect(rgb.getPixel(0, 0).g.toInt(), 20);
      expect(rgb.getPixel(0, 0).b.toInt(), 30);
      final rbg = ImageChannelSwap.apply(source, order: 'rbg');
      expect(rbg.getPixel(0, 0).r.toInt(), 10);
      expect(rbg.getPixel(0, 0).g.toInt(), 30);
      expect(rbg.getPixel(0, 0).b.toInt(), 20);
      final grb = ImageChannelSwap.apply(source, order: 'GRB');
      expect(grb.getPixel(0, 0).r.toInt(), 20);
      expect(grb.getPixel(0, 0).g.toInt(), 10);
      expect(grb.getPixel(0, 0).b.toInt(), 30);
      final gbr = ImageChannelSwap.apply(source, order: 'GBR');
      expect(gbr.getPixel(0, 0).r.toInt(), 20);
      expect(gbr.getPixel(0, 0).g.toInt(), 30);
      expect(gbr.getPixel(0, 0).b.toInt(), 10);
      final brg = ImageChannelSwap.apply(source, order: 'BRG');
      expect(brg.getPixel(0, 0).r.toInt(), 30);
      expect(brg.getPixel(0, 0).g.toInt(), 10);
      expect(brg.getPixel(0, 0).b.toInt(), 20);
      expect(channelSwapOrders.length, 6);
      expect(
        () => ImageChannelSwap.apply(source, order: 'XYZ'),
        throwsArgumentError,
      );
      expect(
        () => ImageChannelSwap.apply(source, order: ''),
        throwsArgumentError,
      );
    });

    test('encodes channel-swapped images and validates options', () {
      final source = img.Image(width: 2, height: 2, numChannels: 4);
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 2; x++) {
          source.setPixelRgba(x, y, 200, 100, 50, 128);
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final pngOut = ImageChannelSwap.applyBytes(pngBytes, order: 'BGR');
      final decoded = img.decodePng(pngOut)!;
      expect(decoded.getPixel(0, 0).r.toInt(), 50);
      expect(decoded.getPixel(0, 0).g.toInt(), 100);
      expect(decoded.getPixel(0, 0).b.toInt(), 200);
      expect(decoded.getPixel(0, 0).a.toInt(), 128);

      final jpgOut = ImageChannelSwap.applyBytes(
        pngBytes,
        order: 'BGR',
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      final decodedJpg = img.decodeJpg(jpgOut)!;
      expect(decodedJpg.width, 2);
      expect(decodedJpg.height, 2);
      expect(
        decodedJpg.getPixel(0, 0).r.toInt(),
        lessThan(decodedJpg.getPixel(0, 0).b.toInt()),
      );

      expect(
        () => ImageChannelSwap.applyBytes(pngBytes, order: 'XYZ'),
        throwsArgumentError,
      );
      expect(
        () => ImageChannelSwap.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageChannelSwap.applyBytes(pngBytes, outputFormat: 'bmp'),
        throwsArgumentError,
      );
      expect(
        () => ImageChannelSwap.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageChannelSwap.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Random Picker', () {
    test('picks unique random items from a list', () {
      expect(parsePickerItems('Alice\n\n Bob \r\nCharlie\r\n'), [
        'Alice',
        'Bob',
        'Charlie',
      ]);
      expect(parsePickerItems('   \n\n'), isEmpty);
      final picksA = pickRandomItems(
        'Alice\nBob\nCharlie\nDiana',
        count: 2,
        random: math.Random(42),
      );
      final picksB = pickRandomItems(
        'Alice\nBob\nCharlie\nDiana',
        count: 2,
        random: math.Random(42),
      );
      expect(picksA, orderedEquals(picksB));
      expect(picksA.length, 2);
      expect(picksA.toSet().length, 2);
      for (final pick in picksA) {
        expect(['Alice', 'Bob', 'Charlie', 'Diana'], contains(pick));
      }
      final all = pickRandomItems('A\nB\nC', count: 3, random: math.Random(7));
      expect(all.toSet(), {'A', 'B', 'C'});
      expect(all.length, 3);
      final single = pickRandomItem(
        'Alpha\nBeta\nGamma',
        random: math.Random(5),
      );
      expect(['Alpha', 'Beta', 'Gamma'], contains(single));
      expect(
        pickRandomItem('Alpha\nBeta\nGamma', random: math.Random(5)),
        single,
      );
      expect(() => pickRandomItems('A\nB', count: 0), throwsArgumentError);
      expect(() => pickRandomItems('', count: 1), throwsArgumentError);
      expect(() => pickRandomItems('  \n ', count: 1), throwsArgumentError);
      expect(() => pickRandomItems('A\nB', count: 3), throwsArgumentError);
    });

    test('handles duplicate lines as separate items', () {
      final picks = pickRandomItems(
        'A\nA\nB',
        count: 3,
        random: math.Random(1),
      );
      expect(picks.length, 3);
      expect(picks.where((item) => item == 'A').length, 2);
      expect(picks.where((item) => item == 'B').length, 1);
    });
  });

  group('Nginx Config Generator', () {
    test('builds reverse proxy and HTTPS configs', () {
      final config = buildNginxConfig(const NginxProxyOptions());
      expect(config, contains('server {'));
      expect(config, contains('    listen 80;'));
      expect(config, contains('    server_name example.com;'));
      expect(config, contains('    client_max_body_size 10m;'));
      expect(config, contains('        proxy_pass http://127.0.0.1:3000;'));
      expect(config, contains(r'        proxy_set_header Host $host;'));
      expect(
        config,
        contains(r'        proxy_set_header X-Forwarded-Proto $scheme;'),
      );
      expect(
        config,
        contains(r'        proxy_set_header Upgrade $http_upgrade;'),
      );
      expect(
        config,
        contains(r'        proxy_set_header Connection "upgrade";'),
      );
      expect(config.endsWith('}'), isTrue);

      final https = buildNginxConfig(
        const NginxProxyOptions(
          serverName: 'app.example.com',
          upstreamHost: 'api.internal',
          upstreamPort: 8080,
          clientMaxBodyMb: 0,
          enableWebSocket: false,
          forceHttps: true,
        ),
      );
      expect(https, contains('    listen 443 ssl;'));
      expect(https, contains('    http2 on;'));
      expect(https, contains(r'    return 301 https://$host$request_uri;'));
      expect(
        https,
        contains('# ssl_certificate     /etc/ssl/certs/app.example.com.crt;'),
      );
      expect(https, contains('proxy_pass http://api.internal:8080;'));
      expect(https, isNot(contains('client_max_body_size')));
      expect(https, isNot(contains('Upgrade')));
      expect(
        RegExp(r'^server \{', multiLine: true).allMatches(https).length,
        2,
      );

      final custom = buildNginxConfig(
        const NginxProxyOptions(
          serverName: '*.example.com',
          listenPort: 8080,
          enableWebSocket: false,
        ),
      );
      expect(custom, contains('    listen 8080;'));
      expect(custom, contains('    server_name *.example.com;'));
    });

    test('validates nginx proxy options', () {
      expect(
        () => buildNginxConfig(const NginxProxyOptions(serverName: '')),
        throwsArgumentError,
      );
      expect(
        () => buildNginxConfig(const NginxProxyOptions(serverName: 'bad name')),
        throwsArgumentError,
      );
      expect(
        () => buildNginxConfig(const NginxProxyOptions(serverName: 'http://x')),
        throwsArgumentError,
      );
      expect(
        () => buildNginxConfig(const NginxProxyOptions(listenPort: 0)),
        throwsArgumentError,
      );
      expect(
        () => buildNginxConfig(const NginxProxyOptions(listenPort: 65536)),
        throwsArgumentError,
      );
      expect(
        () => buildNginxConfig(const NginxProxyOptions(upstreamHost: '')),
        throwsArgumentError,
      );
      expect(
        () =>
            buildNginxConfig(const NginxProxyOptions(upstreamHost: 'bad host')),
        throwsArgumentError,
      );
      expect(
        () => buildNginxConfig(const NginxProxyOptions(upstreamPort: 0)),
        throwsArgumentError,
      );
      expect(
        () => buildNginxConfig(const NginxProxyOptions(upstreamPort: 65536)),
        throwsArgumentError,
      );
      expect(
        () => buildNginxConfig(const NginxProxyOptions(clientMaxBodyMb: -1)),
        throwsArgumentError,
      );
      expect(
        () => buildNginxConfig(const NginxProxyOptions(clientMaxBodyMb: 1025)),
        throwsArgumentError,
      );
    });
  });

  group('Text Aligner', () {
    test('aligns text left, right, and center', () {
      expect(alignText(''), '');
      expect(alignText('a\nbb', width: 6), 'a     \nbb    ');
      expect(alignText('a\nbb', alignment: 'right', width: 5), '    a\n   bb');
      expect(alignText('a\nbb', alignment: 'center', width: 5), '  a  \n bb  ');
      expect(alignText('a\nbbb'), 'a  \nbbb');
      expect(alignText('a\nbbb', alignment: 'right'), '  a\nbbb');
      expect(alignText('a\nbbb', alignment: 'center'), ' a \nbbb');
      expect(
        alignText('a\nbb', alignment: 'center', width: 4, fill: '.'),
        '.a..\n.bb.',
      );
      expect(alignText('ab\r\nc', width: 3), 'ab \nc  ');
      expect(alignText('abc', width: 3), 'abc');
      expect(textAlignmentModes, ['left', 'right', 'center']);
      expect(textAlignmentLabels['center'], 'Center');
    });

    test('validates text alignment options', () {
      expect(() => alignText('a', alignment: 'justify'), throwsArgumentError);
      expect(() => alignText('a', width: -1), throwsArgumentError);
      expect(() => alignText('a', width: 501), throwsArgumentError);
      expect(() => alignText('a', fill: ''), throwsArgumentError);
      expect(() => alignText('a', fill: 'ab'), throwsArgumentError);
      expect(() => alignText('abcd', width: 3), throwsArgumentError);
      expect(() => alignText('a\nbcd', width: 2), throwsArgumentError);
    });
  });

  group('Image Circle Crop', () {
    test('center-crops and masks to a circle', () {
      final source = img.Image(width: 8, height: 8, numChannels: 4);
      for (var y = 0; y < 8; y++) {
        for (var x = 0; x < 8; x++) {
          source.setPixelRgba(x, y, 100, 150, 200, 255);
        }
      }
      source.setPixelRgba(4, 4, 10, 20, 30, 128);
      final output = ImageCircleCrop.apply(source);
      expect(output.width, 8);
      expect(output.height, 8);
      expect(output.getPixel(4, 4).r.toInt(), 10);
      expect(output.getPixel(4, 4).g.toInt(), 20);
      expect(output.getPixel(4, 4).b.toInt(), 30);
      expect(output.getPixel(4, 4).a.toInt(), 128);
      expect(output.getPixel(0, 0).a.toInt(), 0);
      final edge = output.getPixel(0, 4).a.toInt();
      expect(edge, greaterThan(0));
      expect(edge, lessThan(255));
      expect(output.getPixel(3, 4).a.toInt(), 255);
      expect(source.getPixel(4, 4).a.toInt(), 128);

      final wide = img.Image(width: 10, height: 6, numChannels: 4);
      for (var y = 0; y < 6; y++) {
        for (var x = 0; x < 10; x++) {
          wide.setPixelRgba(x, y, 0, 0, 0, 255);
        }
      }
      wide.setPixelRgba(5, 3, 11, 22, 33, 255);
      final cropped = ImageCircleCrop.apply(wide);
      expect(cropped.width, 6);
      expect(cropped.height, 6);
      expect(cropped.getPixel(3, 3).r.toInt(), 11);
      expect(cropped.getPixel(3, 3).g.toInt(), 22);
      expect(cropped.getPixel(3, 3).b.toInt(), 33);
      expect(cropped.getPixel(3, 3).a.toInt(), 255);
      expect(cropped.getPixel(0, 0).a.toInt(), 0);
    });

    test('encodes circle-cropped images and validates options', () {
      final source = img.Image(width: 8, height: 8, numChannels: 4);
      for (var y = 0; y < 8; y++) {
        for (var x = 0; x < 8; x++) {
          source.setPixelRgba(x, y, 200, 100, 50, 255);
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final pngOut = ImageCircleCrop.applyBytes(pngBytes);
      final decoded = img.decodePng(pngOut)!;
      expect(decoded.width, 8);
      expect(decoded.height, 8);
      expect(decoded.getPixel(0, 0).a.toInt(), 0);
      expect(decoded.getPixel(4, 4).a.toInt(), 255);

      final jpgOut = ImageCircleCrop.applyBytes(
        pngBytes,
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      final decodedJpg = img.decodeJpg(jpgOut)!;
      expect(decodedJpg.width, 8);
      expect(decodedJpg.height, 8);

      expect(
        () => ImageCircleCrop.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageCircleCrop.applyBytes(pngBytes, outputFormat: 'bmp'),
        throwsArgumentError,
      );
      expect(
        () => ImageCircleCrop.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageCircleCrop.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Calendar Generator', () {
    test('computes ISO week numbers and month calendars', () {
      expect(isoWeekNumber(DateTime(2026, 1, 1)), 1);
      expect(isoWeekNumber(DateTime(2025, 12, 29)), 1);
      expect(isoWeekNumber(DateTime(2021, 1, 1)), 53);
      expect(isoWeekNumber(DateTime(2020, 12, 31)), 53);
      expect(isoWeekNumber(DateTime(2024, 12, 30)), 1);
      expect(isoWeekNumber(DateTime(2024, 12, 29)), 52);
      expect(calendarMonthNames.length, 12);
      expect(calendarMonthNames[0], 'January');
      expect(calendarMonthNames[11], 'December');

      final january = generateMonthCalendar(
        2026,
        1,
        weekStartsMonday: true,
        showWeekNumbers: true,
      );
      final lines = january.split('\n');
      expect(lines.length, 7);
      expect(lines[0].trim(), 'January 2026');
      expect(lines[0].length, 24);
      expect(lines[1], 'Wk  Mo Tu We Th Fr Sa Su');
      expect(lines[2], startsWith('01  '));
      expect(lines[2], contains(' 1  2  3  4'));
      expect(lines[3], startsWith('02  '));
      expect(lines[3], contains(' 5  6  7  8  9 10 11'));
      expect(lines[6], startsWith('05  '));
      expect(lines[6], contains('26 27 28 29 30 31'));

      final sundayStart = generateMonthCalendar(
        2026,
        1,
        weekStartsMonday: false,
      );
      final sundayLines = sundayStart.split('\n');
      expect(sundayLines.length, 7);
      expect(sundayLines[0].trim(), 'January 2026');
      expect(sundayLines[0].length, 20);
      expect(sundayLines[1], 'Su Mo Tu We Th Fr Sa');
      expect(sundayLines[2], contains(' 1  2  3'));

      final leapFebruary = generateMonthCalendar(2024, 2);
      expect(leapFebruary, contains('29'));
      final nonLeapFebruary = generateMonthCalendar(2025, 2);
      expect(nonLeapFebruary, isNot(contains('29')));
      expect(generateMonthCalendar(2026, 12), contains('December 2026'));
    });

    test('validates calendar year and month', () {
      expect(() => generateMonthCalendar(0, 1), throwsArgumentError);
      expect(() => generateMonthCalendar(10000, 1), throwsArgumentError);
      expect(() => generateMonthCalendar(2026, 0), throwsArgumentError);
      expect(() => generateMonthCalendar(2026, 13), throwsArgumentError);
    });
  });
  group('Gitattributes Generator', () {
    test(
      'builds gitattributes sections for text, binaries, LFS, and scripts',
      () {
        const options = GitattributesOptions(
          trackLfs: true,
          linguistHints: true,
        );
        final content = buildGitattributesContent(options);
        expect(content, contains('* text=auto eol=lf'));
        expect(content, contains('*.sh text eol=lf'));
        expect(content, contains('*.bat text eol=crlf'));
        expect(content, contains('*.png filter=lfs diff=lfs merge=lfs -text'));
        expect(content, isNot(contains('*.png binary')));
        expect(content, contains('*.bmp binary'));
        expect(content, contains('docs/** linguist-documentation'));
        expect(content, contains('build/** linguist-generated'));
        final native = buildGitattributesContent(
          const GitattributesOptions(
            lineEnding: 'native',
            markBinaries: false,
            scriptLineEndings: false,
          ),
        );
        expect(native, contains('* text=auto'));
        expect(native, isNot(contains('eol=')));
        final crlf = buildGitattributesContent(
          const GitattributesOptions(
            lineEnding: 'crlf',
            markBinaries: false,
            scriptLineEndings: false,
          ),
        );
        expect(crlf, contains('* text=auto eol=crlf'));
        final minimal = buildGitattributesContent(
          const GitattributesOptions(
            normalizeText: false,
            markBinaries: false,
            scriptLineEndings: false,
          ),
        );
        expect(minimal, isEmpty);
      },
    );

    test('validates gitattributes line endings', () {
      expect(
        () => buildGitattributesContent(
          const GitattributesOptions(lineEnding: 'mac'),
        ),
        throwsArgumentError,
      );
    });
  });

  group('Text Line Numberer', () {
    test('numbers lines with start, step, padding, and blank skipping', () {
      expect(numberTextLines('a\nb\nc'), '1: a\n2: b\n3: c');
      expect(
        numberTextLines('a\nb\nc', start: 10, step: 5),
        '10: a\n15: b\n20: c',
      );
      expect(
        numberTextLines('a\nb', padding: 3, zeroPad: true),
        '001: a\n002: b',
      );
      expect(numberTextLines('a\nb', padding: 3), '  1: a\n  2: b');
      expect(numberTextLines('a\n\nb', skipBlankLines: true), '1: a\n2: b');
      expect(
        numberTextLines('a\n\nb', skipBlankLines: false),
        '1: a\n2: \n3: b',
      );
      expect(numberTextLines('a\nb', separator: ' | '), '1 | a\n2 | b');
      expect(numberTextLines('a\r\nb'), '1: a\n2: b');
      expect(numberTextLines('a\nb\n'), '1: a\n2: b');
      expect(numberTextLines('a\nb\nc', start: 8), ' 8: a\n 9: b\n10: c');
      expect(numberTextLines(''), '');
      expect(numberTextLines('\n\n', skipBlankLines: true), '');
    });

    test('validates line numbering options', () {
      expect(() => numberTextLines('a', start: -1), throwsArgumentError);
      expect(() => numberTextLines('a', start: 1000001), throwsArgumentError);
      expect(() => numberTextLines('a', step: 0), throwsArgumentError);
      expect(() => numberTextLines('a', step: 10001), throwsArgumentError);
      expect(() => numberTextLines('a', padding: -1), throwsArgumentError);
      expect(() => numberTextLines('a', padding: 13), throwsArgumentError);
      expect(() => numberTextLines('a', separator: '\n'), throwsArgumentError);
      expect(
        () => numberTextLines('a', separator: '12345678901'),
        throwsArgumentError,
      );
    });
  });

  group('Image Reflection', () {
    test('adds a mirrored reflection with gap, opacity, and fade', () {
      final source = img.Image(width: 4, height: 4, numChannels: 4);
      for (var y = 0; y < 4; y++) {
        for (var x = 0; x < 4; x++) {
          source.setPixelRgba(x, y, x * 10, y * 20, 50, 255);
        }
      }
      source.setPixelRgba(0, 2, 78, 90, 123, 255);
      source.setPixelRgba(0, 3, 12, 34, 56, 255);
      final reflected = ImageReflection.apply(
        source,
        heightFraction: 0.5,
        gap: 2,
        opacity: 0.8,
        fade: true,
      );
      expect(reflected.width, 4);
      expect(reflected.height, 8);
      expect(reflected.getPixel(0, 3).a.toInt(), 255);
      expect(reflected.getPixel(0, 3).r.toInt(), 12);
      expect(reflected.getPixel(0, 4).a.toInt(), 0);
      expect(reflected.getPixel(0, 5).a.toInt(), 0);
      final near = reflected.getPixel(0, 6);
      expect(near.r.toInt(), 12);
      expect(near.g.toInt(), 34);
      expect(near.b.toInt(), 56);
      expect(near.a.toInt(), 204);
      final far = reflected.getPixel(0, 7);
      expect(far.r.toInt(), 78);
      expect(far.g.toInt(), 90);
      expect(far.b.toInt(), 123);
      expect(far.a.toInt(), 102);

      final flat = ImageReflection.apply(
        source,
        heightFraction: 0.5,
        gap: 0,
        opacity: 0.5,
        fade: false,
      );
      expect(flat.height, 6);
      expect(flat.getPixel(0, 4).a.toInt(), 128);
      expect(flat.getPixel(0, 5).a.toInt(), 128);
    });

    test('encodes reflected images and validates options', () {
      final source = img.Image(width: 4, height: 4, numChannels: 4);
      for (var y = 0; y < 4; y++) {
        for (var x = 0; x < 4; x++) {
          source.setPixelRgba(x, y, 200, 100, 50, 255);
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final pngOut = ImageReflection.applyBytes(pngBytes);
      final decoded = img.decodePng(pngOut)!;
      expect(decoded.width, 4);
      expect(decoded.height, 4 + 8 + 2);
      expect(decoded.getPixel(0, 4).a.toInt(), 0);

      final jpgOut = ImageReflection.applyBytes(
        pngBytes,
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      final decodedJpg = img.decodeJpg(jpgOut)!;
      expect(decodedJpg.width, 4);
      expect(decodedJpg.height, 14);

      expect(
        () => ImageReflection.apply(source, heightFraction: 0.01),
        throwsArgumentError,
      );
      expect(
        () => ImageReflection.apply(source, heightFraction: 1.1),
        throwsArgumentError,
      );
      expect(() => ImageReflection.apply(source, gap: -1), throwsArgumentError);
      expect(
        () => ImageReflection.apply(source, gap: 501),
        throwsArgumentError,
      );
      expect(
        () => ImageReflection.apply(source, opacity: -0.1),
        throwsArgumentError,
      );
      expect(
        () => ImageReflection.apply(source, opacity: 1.1),
        throwsArgumentError,
      );
      expect(
        () => ImageReflection.apply(source, opacity: double.nan),
        throwsArgumentError,
      );
      expect(
        () => ImageReflection.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageReflection.applyBytes(pngBytes, outputFormat: 'bmp'),
        throwsArgumentError,
      );
      expect(
        () => ImageReflection.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageReflection.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('ISO 8601 Duration Converter', () {
    test('parses, formats, and breaks down ISO durations', () {
      final full = parseIsoDuration('P1Y2M3DT4H5M6S');
      expect(full.years, 1);
      expect(full.months, 2);
      expect(full.weeks, 0);
      expect(full.days, 3);
      expect(full.hours, 4);
      expect(full.minutes, 5);
      expect(full.seconds, 6);
      expect(full.negative, isFalse);
      expect(full.totalSeconds, 36993906);
      expect(formatIsoDuration(full), 'P1Y2M3DT4H5M6S');
      expect(
        formatIsoDurationBreakdown(full),
        '1 year, 2 months, 3 days, 4 hours, 5 minutes, 6 seconds',
      );
      final weeks = parseIsoDuration('P2W');
      expect(weeks.weeks, 2);
      expect(weeks.totalSeconds, 14 * 86400);
      expect(formatIsoDuration(weeks), 'P2W');
      final negative = parseIsoDuration('-PT1H30M');
      expect(negative.negative, isTrue);
      expect(negative.totalSeconds, -5400);
      expect(formatIsoDuration(negative), '-PT1H30M');
      expect(formatIsoDurationBreakdown(negative), '-1 hour, 30 minutes');
      final zero = parseIsoDuration('PT0S');
      expect(zero.totalSeconds, 0);
      expect(formatIsoDuration(zero), 'PT0S');
      expect(formatIsoDurationBreakdown(zero), '0 seconds');
      expect(formatIsoDuration(parseIsoDuration('P3D')), 'P3D');
      expect(formatIsoDuration(parseIsoDuration('PT45S')), 'PT45S');
      expect(formatIsoDuration(parseIsoDuration(' P1DT2H30M ')), 'P1DT2H30M');
      expect(formatIsoDurationFromSeconds(90061), 'P1DT1H1M1S');
      expect(formatIsoDurationFromSeconds(-5400), '-PT1H30M');
      expect(formatIsoDurationFromSeconds(0), 'PT0S');
      expect(formatIsoDurationFromSeconds(86400), 'P1D');
      expect(formatIsoDurationFromSeconds(59), 'PT59S');
      expect(formatIsoDurationFromSeconds(3720), 'PT1H2M');
      expect(formatIsoDurationFromSeconds(86400 * 3 + 3661), 'P3DT1H1M1S');
    });

    test('validates ISO duration input', () {
      expect(() => parseIsoDuration(''), throwsFormatException);
      expect(() => parseIsoDuration('P'), throwsFormatException);
      expect(() => parseIsoDuration('PT'), throwsFormatException);
      expect(() => parseIsoDuration('P1YT'), throwsFormatException);
      expect(() => parseIsoDuration('1D'), throwsFormatException);
      expect(() => parseIsoDuration('P1H'), throwsFormatException);
      expect(() => parseIsoDuration('PT1D'), throwsFormatException);
      expect(() => parseIsoDuration('P1W2D'), throwsFormatException);
      expect(() => parseIsoDuration('P1.5D'), throwsFormatException);
      expect(() => parseIsoDuration('P-1D'), throwsFormatException);
      expect(() => parseIsoDuration('P1000001D'), throwsFormatException);
      expect(
        () => formatIsoDurationFromSeconds(isoMaxDurationSeconds + 1),
        throwsArgumentError,
      );
      expect(
        () => formatIsoDurationFromSeconds(-isoMaxDurationSeconds - 1),
        throwsArgumentError,
      );
      expect(
        () => formatIsoDuration(const IsoDuration(days: -1)),
        throwsArgumentError,
      );
      expect(
        () => formatIsoDuration(const IsoDuration(days: 1000001)),
        throwsArgumentError,
      );
    });
  });
  group('Systemd Service Generator', () {
    test('builds systemd unit files with service and install sections', () {
      const options = SystemdServiceOptions(
        serviceName: 'myapp',
        description: 'My App',
        execStart: '/opt/myapp/bin/server --port 8080',
        workingDirectory: '/opt/myapp',
        user: 'app',
        group: 'app',
        environment: ['PORT=8080', 'GREETING=Hello world'],
        restart: 'on-failure',
        afterNetwork: true,
        enableOnBoot: true,
      );
      final unit = buildSystemdServiceUnit(options);
      expect(unit, contains('# myapp.service'));
      expect(unit, contains('[Unit]'));
      expect(unit, contains('Description=My App'));
      expect(unit, contains('After=network.target'));
      expect(unit, contains('[Service]'));
      expect(unit, contains('Type=simple'));
      expect(unit, contains('ExecStart=/opt/myapp/bin/server --port 8080'));
      expect(unit, contains('WorkingDirectory=/opt/myapp'));
      expect(unit, contains('User=app'));
      expect(unit, contains('Group=app'));
      expect(unit, contains('Environment="PORT=8080"'));
      expect(unit, contains('Environment="GREETING=Hello world"'));
      expect(unit, contains('Restart=on-failure'));
      expect(unit, contains('RestartSec=5'));
      expect(unit, contains('[Install]'));
      expect(unit, contains('WantedBy=multi-user.target'));

      final minimal = buildSystemdServiceUnit(
        const SystemdServiceOptions(
          serviceName: 'worker.service',
          description: 'Worker',
          execStart: '/usr/bin/worker',
          environment: ['URL=https://example.com/100%'],
          restart: 'no',
          afterNetwork: false,
          enableOnBoot: false,
        ),
      );
      expect(minimal, contains('# worker.service'));
      expect(minimal, contains('Environment="URL=https://example.com/100%%"'));
      expect(minimal, contains('Restart=no'));
      expect(minimal, isNot(contains('RestartSec=')));
      expect(minimal, isNot(contains('After=')));
      expect(minimal, isNot(contains('WorkingDirectory=')));
      expect(minimal, isNot(contains('[Install]')));
    });

    test('validates systemd unit options', () {
      expect(
        () => buildSystemdServiceUnit(
          const SystemdServiceOptions(
            serviceName: 'bad name',
            description: 'x',
            execStart: '/bin/x',
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSystemdServiceUnit(
          const SystemdServiceOptions(description: ' ', execStart: '/bin/x'),
        ),
        throwsArgumentError,
      );
      expect(
        () =>
            buildSystemdServiceUnit(const SystemdServiceOptions(execStart: '')),
        throwsArgumentError,
      );
      expect(
        () => buildSystemdServiceUnit(
          const SystemdServiceOptions(execStart: '/bin/x\n/bin/y'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSystemdServiceUnit(
          const SystemdServiceOptions(restart: 'sometimes'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSystemdServiceUnit(
          const SystemdServiceOptions(environment: ['NOEQUALS']),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSystemdServiceUnit(
          const SystemdServiceOptions(environment: ['1BAD=x']),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSystemdServiceUnit(
          const SystemdServiceOptions(environment: ['A=x\nB=y']),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSystemdServiceUnit(
          const SystemdServiceOptions(user: 'bad user'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSystemdServiceUnit(
          const SystemdServiceOptions(group: 'bad group'),
        ),
        throwsArgumentError,
      );
    });
  });

  group('Unicode Text Styler', () {
    test('maps letters and digits into Unicode styled variants', () {
      expect(
        stylifyText('Abz09', style: 'bold'),
        '\u{1D400}\u{1D41B}\u{1D433}\u{1D7CE}\u{1D7D7}',
      );
      expect(stylifyText('Ah', style: 'italic'), '\u{1D434}\u210E');
      expect(stylifyText('A', style: 'boldItalic'), '\u{1D468}');
      expect(stylifyText('A1', style: 'monospace'), '\u{1D670}\u{1D7F7}');
      expect(stylifyText('Be', style: 'script'), '\u212C\u212F');
      expect(stylifyText('A', style: 'boldScript'), '\u{1D4D0}');
      expect(stylifyText('CZ', style: 'fraktur'), '\u212D\u2128');
      expect(stylifyText('C0', style: 'doubleStruck'), '\u2102\u{1D7D8}');
      expect(stylifyText('A01', style: 'circled'), '\u24B6\u24EA\u2460');
      expect(stylifyText('A1', style: 'fullwidth'), '\uFF21\uFF11');
      expect(stylifyText('Abx', style: 'smallCaps'), '\u1D00\u0299x');
      expect(
        stylifyText('é! 123', style: 'bold'),
        'é! \u{1D7CF}\u{1D7D0}\u{1D7D1}',
      );
      expect(stylifyText('', style: 'bold'), '');
    });

    test('validates unicode text styles', () {
      expect(() => stylifyText('x', style: 'sparkle'), throwsArgumentError);
    });
  });

  group('Image Drop Shadow', () {
    test('adds an offset drop shadow and blurs its alpha edge', () {
      final source = img.Image(width: 2, height: 2, numChannels: 4);
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 2; x++) {
          source.setPixelRgba(x, y, 200, 50, 25, 255);
        }
      }
      final shadow = ImageDropShadow.apply(
        source,
        offsetX: 2,
        offsetY: 2,
        blurRadius: 0,
        opacity: 0.5,
        padding: 0,
      );
      expect(shadow.width, 6);
      expect(shadow.height, 6);
      expect(shadow.getPixel(0, 0).a.toInt(), 0);
      expect(shadow.getPixel(2, 2).r.toInt(), 200);
      expect(shadow.getPixel(3, 3).a.toInt(), 255);
      final shadowPixel = shadow.getPixel(4, 4);
      expect(shadowPixel.a.toInt(), 128);
      expect(shadowPixel.r.toInt(), 0);
      expect(shadowPixel.g.toInt(), 0);
      expect(shadowPixel.b.toInt(), 0);
      expect(shadow.getPixel(5, 5).a.toInt(), 128);

      final blurred = ImageDropShadow.apply(
        source,
        offsetX: 0,
        offsetY: 0,
        blurRadius: 1,
        opacity: 1,
        padding: 0,
      );
      expect(blurred.width, 4);
      expect(blurred.height, 4);
      final edgeAlpha = blurred.getPixel(0, 1).a.toInt();
      expect(edgeAlpha, greaterThan(0));
      expect(edgeAlpha, lessThan(255));

      final transparent = img.Image(width: 2, height: 2, numChannels: 4);
      transparent.setPixelRgba(0, 0, 100, 100, 100, 0);
      final transparentOut = ImageDropShadow.apply(
        transparent,
        offsetX: 0,
        offsetY: 0,
        blurRadius: 0,
        opacity: 1,
        padding: 0,
      );
      expect(transparentOut.getPixel(0, 0).a.toInt(), 0);
    });

    test('encodes shadowed images and validates options', () {
      final source = img.Image(width: 2, height: 2, numChannels: 4);
      for (var y = 0; y < 2; y++) {
        for (var x = 0; x < 2; x++) {
          source.setPixelRgba(x, y, 200, 100, 50, 255);
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final pngOut = ImageDropShadow.applyBytes(pngBytes);
      final decoded = img.decodePng(pngOut)!;
      expect(decoded.width, 50);
      expect(decoded.height, 50);
      expect(decoded.getPixel(0, 0).a.toInt(), 0);
      expect(decoded.getPixel(24, 24).a.toInt(), 255);

      final jpgOut = ImageDropShadow.applyBytes(
        pngBytes,
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      final decodedJpg = img.decodeJpg(jpgOut)!;
      expect(decodedJpg.width, 50);
      expect(decodedJpg.height, 50);

      expect(
        () => ImageDropShadow.apply(source, offsetX: 201),
        throwsArgumentError,
      );
      expect(
        () => ImageDropShadow.apply(source, offsetY: -201),
        throwsArgumentError,
      );
      expect(
        () => ImageDropShadow.apply(source, blurRadius: -1),
        throwsArgumentError,
      );
      expect(
        () => ImageDropShadow.apply(source, blurRadius: 51),
        throwsArgumentError,
      );
      expect(
        () => ImageDropShadow.apply(source, opacity: -0.1),
        throwsArgumentError,
      );
      expect(
        () => ImageDropShadow.apply(source, opacity: 1.1),
        throwsArgumentError,
      );
      expect(
        () => ImageDropShadow.apply(source, opacity: double.nan),
        throwsArgumentError,
      );
      expect(
        () => ImageDropShadow.apply(source, padding: -1),
        throwsArgumentError,
      );
      expect(
        () => ImageDropShadow.apply(source, padding: 201),
        throwsArgumentError,
      );
      expect(
        () => ImageDropShadow.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageDropShadow.applyBytes(pngBytes, outputFormat: 'bmp'),
        throwsArgumentError,
      );
      expect(
        () => ImageDropShadow.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageDropShadow.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('OpenSSL Command Generator', () {
    test('builds RSA and ECDSA self-signed certificate commands', () {
      const rsa = OpensslCommandOptions(
        commonName: 'example.com',
        sanEntries: ['example.com', 'www.example.com', '127.0.0.1', '::1'],
        days: 365,
        keyType: 'rsa2048',
        keyFile: 'server.key',
        certFile: 'server.crt',
      );
      final rsaCommand = buildOpensslCommand(rsa);
      expect(
        rsaCommand,
        startsWith('openssl req -x509 -newkey rsa:2048 -sha256 -nodes'),
      );
      expect(rsaCommand, contains('-days 365'));
      expect(rsaCommand, contains('-keyout server.key -out server.crt'));
      expect(rsaCommand, contains('-subj "/CN=example.com"'));
      expect(
        rsaCommand,
        contains(
          '-addext "subjectAltName=DNS:example.com,DNS:www.example.com,IP:127.0.0.1,IP:::1"',
        ),
      );

      const ec = OpensslCommandOptions(
        commonName: 'localhost',
        days: 30,
        keyType: 'ec256',
        keyFile: 'local key.pem',
        certFile: 'local cert.pem',
      );
      final ecCommand = buildOpensslCommand(ec);
      expect(
        ecCommand,
        contains('-newkey ec -pkeyopt ec_paramgen_curve:prime256v1'),
      );
      expect(
        ecCommand,
        contains("-keyout 'local key.pem' -out 'local cert.pem'"),
      );
      expect(ecCommand, contains('-addext "subjectAltName=DNS:localhost"'));

      const noSan = OpensslCommandOptions(
        commonName: 'internal',
        includeSan: false,
      );
      final noSanCommand = buildOpensslCommand(noSan);
      expect(noSanCommand, isNot(contains('-addext')));

      const deduped = OpensslCommandOptions(
        commonName: 'example.com',
        sanEntries: ['example.com', 'EXAMPLE.com', 'www.example.com'],
        keyType: 'rsa4096',
      );
      final dedupedCommand = buildOpensslCommand(deduped);
      expect(dedupedCommand, contains('-newkey rsa:4096'));
      expect(
        dedupedCommand,
        contains(
          '-addext "subjectAltName=DNS:example.com,DNS:www.example.com"',
        ),
      );
    });

    test('validates OpenSSL command options', () {
      expect(
        () => buildOpensslCommand(const OpensslCommandOptions(commonName: '')),
        throwsArgumentError,
      );
      expect(
        () => buildOpensslCommand(
          const OpensslCommandOptions(commonName: 'bad host'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildOpensslCommand(const OpensslCommandOptions(days: 0)),
        throwsArgumentError,
      );
      expect(
        () => buildOpensslCommand(const OpensslCommandOptions(days: 3651)),
        throwsArgumentError,
      );
      expect(
        () => buildOpensslCommand(const OpensslCommandOptions(keyType: 'dsa')),
        throwsArgumentError,
      );
      expect(
        () => buildOpensslCommand(
          const OpensslCommandOptions(sanEntries: ['bad host']),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildOpensslCommand(
          const OpensslCommandOptions(sanEntries: ['999.1.1.1']),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildOpensslCommand(
          OpensslCommandOptions(
            sanEntries: [for (var i = 0; i < 33; i++) 'host$i.example.com'],
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildOpensslCommand(const OpensslCommandOptions(keyFile: '')),
        throwsArgumentError,
      );
      expect(
        () => buildOpensslCommand(
          const OpensslCommandOptions(certFile: 'server\n.crt'),
        ),
        throwsArgumentError,
      );
    });
  });
  group('SSH Config Generator', () {
    test('builds SSH host blocks with options and extra directives', () {
      final config = buildSshConfig(
        const SshConfigOptions(
          hostAlias: 'prod',
          hostName: 'prod.example.com',
          user: 'deploy',
          port: 2222,
          identityFile: '~/.ssh/prod_ed25519',
          forwardAgent: true,
          keepAlive: true,
          compression: true,
          extraOptions: ['LocalForward 8080 localhost:80', '  '],
        ),
      );
      expect(config.split('\n').first, 'Host prod');
      expect(config, contains('    HostName prod.example.com'));
      expect(config, contains('    User deploy'));
      expect(config, contains('    Port 2222'));
      expect(config, contains('    IdentityFile ~/.ssh/prod_ed25519'));
      expect(config, contains('    ServerAliveInterval 60'));
      expect(config, contains('    ForwardAgent yes'));
      expect(config, contains('    Compression yes'));
      expect(config, contains('    LocalForward 8080 localhost:80'));

      final minimal = buildSshConfig(
        const SshConfigOptions(
          hostAlias: 'box',
          hostName: '',
          user: '',
          port: 22,
          identityFile: '',
          forwardAgent: false,
          keepAlive: false,
          compression: false,
        ),
      );
      expect(minimal, 'Host box\n    Port 22');
    });

    test('validates SSH config options', () {
      expect(
        () => buildSshConfig(const SshConfigOptions(hostAlias: 'bad alias')),
        throwsArgumentError,
      );
      expect(
        () => buildSshConfig(const SshConfigOptions(hostAlias: '')),
        throwsArgumentError,
      );
      expect(
        () => buildSshConfig(const SshConfigOptions(hostName: 'bad host')),
        throwsArgumentError,
      );
      expect(
        () => buildSshConfig(const SshConfigOptions(user: 'bad user')),
        throwsArgumentError,
      );
      expect(
        () => buildSshConfig(const SshConfigOptions(port: 0)),
        throwsArgumentError,
      );
      expect(
        () => buildSshConfig(const SshConfigOptions(port: 65536)),
        throwsArgumentError,
      );
      expect(
        () => buildSshConfig(const SshConfigOptions(identityFile: 'a\nb')),
        throwsArgumentError,
      );
      expect(
        () => buildSshConfig(const SshConfigOptions(extraOptions: ['A\nB'])),
        throwsArgumentError,
      );
    });
  });

  group('Text Truncator', () {
    test('truncates text with suffix, word boundaries, and per-line mode', () {
      expect(truncateText('Hello world', maxLength: 11), 'Hello world');
      expect(
        truncateText(
          'Hello world',
          maxLength: 5,
          suffix: '',
          wordBoundary: false,
        ),
        'Hello',
      );
      expect(
        truncateText('Hello world from Dexor', maxLength: 12),
        'Hello world…',
      );
      expect(truncateText('Hello world from Dexor', maxLength: 10), 'Hello…');
      expect(
        truncateText('Hello world from Dexor', maxLength: 10, suffix: '...'),
        'Hello...',
      );
      expect(
        truncateText(
          'Hello world from Dexor',
          maxLength: 10,
          wordBoundary: false,
        ),
        'Hello wor…',
      );
      expect(truncateText('Hello world', maxLength: 3, suffix: '...'), '...');
      expect(
        truncateText(
          'Short\nThis line is long\nTiny',
          maxLength: 10,
          perLine: true,
        ),
        'Short\nThis line…\nTiny',
      );
      expect(truncateText('abcd\r\nefgh', maxLength: 20), 'abcd\nefgh');
      expect(truncateText('', maxLength: 10), '');
    });

    test('validates text truncation options', () {
      expect(() => truncateText('x', maxLength: 0), throwsArgumentError);
      expect(() => truncateText('x', maxLength: 10001), throwsArgumentError);
      expect(
        () => truncateText('abcdef', maxLength: 4, suffix: '.....'),
        throwsArgumentError,
      );
      expect(
        () => truncateText('abcdef', maxLength: 4, suffix: '\n'),
        throwsArgumentError,
      );
    });
  });

  group('Image Color Splash', () {
    test('keeps target colors and converts other pixels to grayscale', () {
      final source = img.Image(width: 4, height: 1, numChannels: 4);
      source.setPixelRgba(0, 0, 255, 0, 0, 255);
      source.setPixelRgba(1, 0, 0, 255, 0, 128);
      source.setPixelRgba(2, 0, 240, 10, 10, 200);
      source.setPixelRgba(3, 0, 10, 20, 30, 0);
      final output = ImageColorSplash.apply(
        source,
        targetR: 255,
        targetG: 0,
        targetB: 0,
        tolerance: 0,
      );
      final kept = output.getPixel(0, 0);
      expect(kept.r.toInt(), 255);
      expect(kept.g.toInt(), 0);
      expect(kept.b.toInt(), 0);
      expect(kept.a.toInt(), 255);
      final green = output.getPixel(1, 0);
      expect(green.r.toInt(), 150);
      expect(green.g.toInt(), 150);
      expect(green.b.toInt(), 150);
      expect(green.a.toInt(), 128);
      final near = output.getPixel(2, 0);
      expect(near.r.toInt(), 79);
      expect(near.g.toInt(), 79);
      expect(near.b.toInt(), 79);
      expect(near.a.toInt(), 200);
      final transparent = output.getPixel(3, 0);
      expect(transparent.r.toInt(), 18);
      expect(transparent.g.toInt(), 18);
      expect(transparent.b.toInt(), 18);
      expect(transparent.a.toInt(), 0);

      final lenient = ImageColorSplash.apply(
        source,
        targetR: 255,
        targetG: 0,
        targetB: 0,
        tolerance: 0.1,
      );
      expect(lenient.getPixel(2, 0).r.toInt(), 240);
      expect(lenient.getPixel(2, 0).g.toInt(), 10);
      expect(lenient.getPixel(2, 0).b.toInt(), 10);
      expect(lenient.getPixel(2, 0).a.toInt(), 200);
    });

    test('encodes color splash images and validates options', () {
      final source = img.Image(width: 2, height: 2, numChannels: 4);
      for (var y = 0; y < 2; y++) {
        source.setPixelRgba(0, y, 255, 0, 0, 255);
        source.setPixelRgba(1, y, 0, 0, 255, 255);
      }
      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final pngOut = ImageColorSplash.applyBytes(
        pngBytes,
        targetR: 255,
        targetG: 0,
        targetB: 0,
        tolerance: 0,
      );
      final decoded = img.decodePng(pngOut)!;
      expect(decoded.getPixel(0, 0).r.toInt(), 255);
      expect(decoded.getPixel(1, 0).r.toInt(), 29);
      expect(decoded.getPixel(1, 0).g.toInt(), 29);
      expect(decoded.getPixel(1, 0).b.toInt(), 29);

      final jpgOut = ImageColorSplash.applyBytes(
        pngBytes,
        targetR: 255,
        targetG: 0,
        targetB: 0,
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      final decodedJpg = img.decodeJpg(jpgOut)!;
      expect(decodedJpg.width, 2);
      expect(decodedJpg.height, 2);

      expect(
        () => ImageColorSplash.apply(
          source,
          targetR: 256,
          targetG: 0,
          targetB: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorSplash.apply(
          source,
          targetR: 255,
          targetG: 0,
          targetB: 0,
          tolerance: -0.1,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorSplash.apply(
          source,
          targetR: 255,
          targetG: 0,
          targetB: 0,
          tolerance: 1.1,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorSplash.apply(
          source,
          targetR: 255,
          targetG: 0,
          targetB: 0,
          tolerance: double.nan,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorSplash.applyBytes(
          Uint8List.fromList([1, 2, 3]),
          targetR: 255,
          targetG: 0,
          targetB: 0,
        ),
        throwsFormatException,
      );
      expect(
        () => ImageColorSplash.applyBytes(
          pngBytes,
          targetR: 255,
          targetG: 0,
          targetB: 0,
          outputFormat: 'bmp',
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorSplash.applyBytes(
          pngBytes,
          targetR: 255,
          targetG: 0,
          targetB: 0,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageColorSplash.applyBytes(
          pngBytes,
          targetR: 255,
          targetG: 0,
          targetB: 0,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Recurring Date Generator', () {
    test('generates daily, weekly, monthly, and yearly recurring dates', () {
      final daily = generateRecurringDates(
        DateTime.utc(2026, 1, 1),
        DateTime.utc(2026, 1, 5),
      );
      expect(daily.map(formatYmdDate).toList(), [
        '2026-01-01',
        '2026-01-02',
        '2026-01-03',
        '2026-01-04',
        '2026-01-05',
      ]);
      final everyOtherDay = generateRecurringDates(
        DateTime.utc(2026, 1, 1),
        DateTime.utc(2026, 1, 5),
        step: 2,
      );
      expect(everyOtherDay.map(formatYmdDate).toList(), [
        '2026-01-01',
        '2026-01-03',
        '2026-01-05',
      ]);
      final weekly = generateRecurringDates(
        DateTime.utc(2026, 1, 1),
        DateTime.utc(2026, 1, 29),
        unit: 'week',
      );
      expect(weekly.map(formatYmdDate).toList(), [
        '2026-01-01',
        '2026-01-08',
        '2026-01-15',
        '2026-01-22',
        '2026-01-29',
      ]);
      final monthly = generateRecurringDates(
        DateTime.utc(2026, 1, 31),
        DateTime.utc(2026, 6, 30),
        unit: 'month',
      );
      expect(monthly.map(formatYmdDate).toList(), [
        '2026-01-31',
        '2026-02-28',
        '2026-03-31',
        '2026-04-30',
        '2026-05-31',
        '2026-06-30',
      ]);
      final biMonthly = generateRecurringDates(
        DateTime.utc(2026, 1, 31),
        DateTime.utc(2026, 5, 31),
        unit: 'month',
        step: 2,
      );
      expect(biMonthly.map(formatYmdDate).toList(), [
        '2026-01-31',
        '2026-03-31',
        '2026-05-31',
      ]);
      final yearly = generateRecurringDates(
        DateTime.utc(2024, 2, 29),
        DateTime.utc(2028, 3, 1),
        unit: 'year',
      );
      expect(yearly.map(formatYmdDate).toList(), [
        '2024-02-29',
        '2025-02-28',
        '2026-02-28',
        '2027-02-28',
        '2028-02-29',
      ]);
      expect(formatYmdDate(parseYmdDate(' 2026-03-04 ')), '2026-03-04');
      final sameDay = generateRecurringDates(
        DateTime.utc(2026, 5, 5),
        DateTime.utc(2026, 5, 5),
        unit: 'year',
      );
      expect(sameDay.map(formatYmdDate).toList(), ['2026-05-05']);
      expect(
        () => generateRecurringDates(
          DateTime.utc(2026, 1, 1),
          DateTime.utc(2026, 1, 5),
          maxResults: 2,
        ),
        throwsArgumentError,
      );
      final exact = generateRecurringDates(
        DateTime.utc(2026, 1, 1),
        DateTime.utc(2026, 1, 2),
        maxResults: 2,
      );
      expect(exact.length, 2);
    });

    test('validates recurring date input', () {
      expect(() => parseYmdDate('2026-2-3'), throwsFormatException);
      expect(() => parseYmdDate('2026-02-30'), throwsFormatException);
      expect(() => parseYmdDate('2026-13-01'), throwsFormatException);
      expect(() => parseYmdDate('0000-01-01'), throwsFormatException);
      expect(() => parseYmdDate('not-a-date'), throwsFormatException);
      expect(
        () => generateRecurringDates(
          DateTime.utc(2026, 1, 5),
          DateTime.utc(2026, 1, 1),
        ),
        throwsArgumentError,
      );
      expect(
        () => generateRecurringDates(
          DateTime.utc(2026, 1, 1),
          DateTime.utc(2026, 1, 5),
          unit: 'hour',
        ),
        throwsArgumentError,
      );
      expect(
        () => generateRecurringDates(
          DateTime.utc(2026, 1, 1),
          DateTime.utc(2026, 1, 5),
          step: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => generateRecurringDates(
          DateTime.utc(2026, 1, 1),
          DateTime.utc(2026, 1, 5),
          step: 1001,
        ),
        throwsArgumentError,
      );
      expect(
        () => generateRecurringDates(
          DateTime.utc(2026, 1, 1),
          DateTime.utc(2026, 1, 5),
          maxResults: 0,
        ),
        throwsArgumentError,
      );
    });
  });
  group('Dockerignore Generator', () {
    test('builds dockerignore sections and custom patterns', () {
      final defaultContent = buildDockerignoreContent(
        const DockerignoreOptions(),
      );
      expect(defaultContent, contains('# Version control\n.git'));
      expect(defaultContent, contains('node_modules'));
      expect(defaultContent, contains('build'));
      expect(defaultContent, contains('.idea'));
      expect(defaultContent, contains('Dockerfile*'));
      expect(defaultContent, isNot(contains('__pycache__')));

      final custom = buildDockerignoreContent(
        const DockerignoreOptions(
          includeNode: false,
          includePython: true,
          extraPatterns: ['*.tmp', '', '!README.md'],
        ),
      );
      expect(custom, contains('__pycache__'));
      expect(custom, contains('.venv'));
      expect(custom, isNot(contains('node_modules')));
      expect(custom, contains('*.tmp'));
      expect(custom, contains('!README.md'));
      expect(custom, contains('# Extra patterns'));

      final deduped = buildDockerignoreContent(
        const DockerignoreOptions(extraPatterns: ['node_modules', '*.tmp']),
      );
      expect(RegExp(r'(^|\n)node_modules(\n|$)').allMatches(deduped).length, 1);
      final minimal = buildDockerignoreContent(
        const DockerignoreOptions(
          includeGit: false,
          includeNode: false,
          includeBuild: false,
          includeIde: false,
          includeDocker: false,
        ),
      );
      expect(minimal, isEmpty);
    });

    test('validates dockerignore extra patterns', () {
      expect(
        () => buildDockerignoreContent(
          const DockerignoreOptions(extraPatterns: ['a\nb']),
        ),
        throwsArgumentError,
      );
    });
  });

  group('Number Extractor', () {
    test('extracts, formats, processes, and summarizes numbers', () {
      const sample =
          'Order #1024 total \$59.99, discount -5.50, qty 3, ref 2048';
      final numbers = extractNumbers(sample);
      expect(numbers, [1024, 59.99, -5.5, 3, 2048]);
      expect(numbers.map(formatNumberValue).toList(), [
        '1024',
        '59.99',
        '-5.5',
        '3',
        '2048',
      ]);
      expect(formatNumberValue(0), '0');
      expect(formatNumberValue(-0.0), '0');
      expect(processNumbers('1 2 2 3.5 -1', unique: true), [1, 2, 3.5, -1]);
      expect(processNumbers('1 2 2 3.5 -1', unique: true, sort: 'ascending'), [
        -1,
        1,
        2,
        3.5,
      ]);
      expect(processNumbers('1 2 2 3.5 -1', unique: true, sort: 'descending'), [
        3.5,
        2,
        1,
        -1,
      ]);
      expect(processNumbers('no numbers here'), isEmpty);
      final summary = summarizeNumbers([1, 2, 3, 4]);
      expect(summary.count, 4);
      expect(summary.sum, 10);
      expect(summary.average, 2.5);
      expect(summary.minimum, 1);
      expect(summary.maximum, 4);
      final empty = summarizeNumbers([]);
      expect(empty.count, 0);
      expect(empty.sum, 0);
      expect(empty.average, 0);
      expect(empty.minimum, 0);
      expect(empty.maximum, 0);
    });

    test('validates number extraction sort order', () {
      expect(() => processNumbers('1', sort: 'random'), throwsArgumentError);
    });
  });

  group('Image Motion Blur', () {
    test('blurs horizontally, vertically, and preserves alpha', () {
      final horizontalSource = img.Image(width: 5, height: 1, numChannels: 4);
      for (var x = 0; x < 5; x++) {
        horizontalSource.setPixelRgba(x, 0, 0, 0, 0, 255);
      }
      horizontalSource.setPixelRgba(2, 0, 100, 100, 100, 255);
      final horizontal = ImageMotionBlur.apply(
        horizontalSource,
        angleDegrees: 0,
        distance: 4,
        samples: 3,
      );
      expect(horizontal.getPixel(2, 0).r.toInt(), 33);
      expect(horizontal.getPixel(2, 0).g.toInt(), 33);
      expect(horizontal.getPixel(2, 0).b.toInt(), 33);
      expect(horizontal.getPixel(2, 0).a.toInt(), 255);

      final verticalSource = img.Image(width: 1, height: 5, numChannels: 4);
      for (var y = 0; y < 5; y++) {
        verticalSource.setPixelRgba(0, y, 0, 0, 0, 255);
      }
      verticalSource.setPixelRgba(0, 2, 90, 90, 90, 255);
      final vertical = ImageMotionBlur.apply(
        verticalSource,
        angleDegrees: 90,
        distance: 4,
        samples: 3,
      );
      expect(vertical.getPixel(0, 2).r.toInt(), 30);
      expect(vertical.getPixel(0, 2).a.toInt(), 255);

      final alphaSource = img.Image(width: 2, height: 1, numChannels: 4);
      alphaSource.setPixelRgba(0, 0, 200, 100, 50, 255);
      alphaSource.setPixelRgba(1, 0, 0, 0, 0, 0);
      final alphaOut = ImageMotionBlur.apply(
        alphaSource,
        angleDegrees: 0,
        distance: 2,
        samples: 3,
      );
      final edge = alphaOut.getPixel(0, 0);
      expect(edge.r.toInt(), 200);
      expect(edge.g.toInt(), 100);
      expect(edge.b.toInt(), 50);
      expect(edge.a.toInt(), 128);
      expect(alphaOut.getPixel(1, 0).r.toInt(), 200);
      expect(alphaOut.getPixel(1, 0).a.toInt(), 128);
    });

    test('encodes motion-blurred images and validates options', () {
      final source = img.Image(width: 4, height: 4, numChannels: 4);
      for (var y = 0; y < 4; y++) {
        for (var x = 0; x < 4; x++) {
          source.setPixelRgba(x, y, 100, 150, 200, 255);
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final pngOut = ImageMotionBlur.applyBytes(
        pngBytes,
        angleDegrees: 45,
        distance: 4,
        samples: 5,
      );
      final decoded = img.decodePng(pngOut)!;
      expect(decoded.width, 4);
      expect(decoded.height, 4);

      final jpgOut = ImageMotionBlur.applyBytes(
        pngBytes,
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      final decodedJpg = img.decodeJpg(jpgOut)!;
      expect(decodedJpg.width, 4);
      expect(decodedJpg.height, 4);

      expect(
        () => ImageMotionBlur.apply(source, angleDegrees: -1),
        throwsArgumentError,
      );
      expect(
        () => ImageMotionBlur.apply(source, angleDegrees: 361),
        throwsArgumentError,
      );
      expect(
        () => ImageMotionBlur.apply(source, angleDegrees: double.nan),
        throwsArgumentError,
      );
      expect(
        () => ImageMotionBlur.apply(source, distance: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageMotionBlur.apply(source, distance: 51),
        throwsArgumentError,
      );
      expect(
        () => ImageMotionBlur.apply(source, samples: 1),
        throwsArgumentError,
      );
      expect(
        () => ImageMotionBlur.apply(source, samples: 32),
        throwsArgumentError,
      );
      expect(
        () => ImageMotionBlur.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageMotionBlur.applyBytes(pngBytes, outputFormat: 'bmp'),
        throwsArgumentError,
      );
      expect(
        () => ImageMotionBlur.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageMotionBlur.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Security.txt Generator', () {
    test('builds security.txt fields in RFC 9116 order', () {
      const options = SecurityTxtOptions(
        contact: 'mailto:security@example.com',
        expires: '2027-12-31',
        preferredLanguages: 'en, de-DE',
        canonical: 'https://example.com/.well-known/security.txt',
        policy: 'https://example.com/security-policy',
        acknowledgments: 'https://example.com/thanks',
        encryption: 'https://example.com/pgp-key.txt',
        hiring: 'https://example.com/jobs',
      );
      final content = buildSecurityTxt(options);
      expect(content.split('\n'), [
        'Contact: mailto:security@example.com',
        'Expires: 2027-12-31',
        'Preferred-Languages: en, de-DE',
        'Canonical: https://example.com/.well-known/security.txt',
        'Policy: https://example.com/security-policy',
        'Acknowledgments: https://example.com/thanks',
        'Hiring: https://example.com/jobs',
        'Encryption: https://example.com/pgp-key.txt',
      ]);

      final minimal = buildSecurityTxt(
        const SecurityTxtOptions(
          contact: 'https://security.example.com/report',
          expires: '2026-12-31',
          preferredLanguages: '',
        ),
      );
      expect(
        minimal,
        'Contact: https://security.example.com/report\nExpires: 2026-12-31',
      );
    });

    test('validates security.txt options', () {
      expect(
        () => buildSecurityTxt(const SecurityTxtOptions(contact: '')),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityTxt(
          const SecurityTxtOptions(contact: 'security@example.com'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityTxt(const SecurityTxtOptions(contact: 'mailto:')),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityTxt(
          const SecurityTxtOptions(contact: 'mailto:a@b.com\n'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityTxt(const SecurityTxtOptions(expires: '2026-2-3')),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityTxt(const SecurityTxtOptions(expires: '2026-02-30')),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityTxt(const SecurityTxtOptions(expires: '0000-01-01')),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityTxt(
          const SecurityTxtOptions(preferredLanguages: 'english'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityTxt(
          const SecurityTxtOptions(preferredLanguages: 'en_US'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityTxt(
          const SecurityTxtOptions(canonical: 'example.com/security.txt'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityTxt(const SecurityTxtOptions(policy: 'https://')),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityTxt(
          const SecurityTxtOptions(acknowledgments: 'https://a b'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityTxt(
          const SecurityTxtOptions(encryption: 'http://x\n'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildSecurityTxt(
          const SecurityTxtOptions(hiring: 'ftp://example.com'),
        ),
        throwsArgumentError,
      );
    });
  });
  group('Dockerfile Generator', () {
    test('builds Dockerfiles with exec-form CMD and optional layers', () {
      final defaultDockerfile = buildDockerfile(const DockerfileOptions());
      expect(defaultDockerfile.split('\n'), [
        'FROM node:20-alpine',
        'WORKDIR /app',
        'COPY package*.json ./',
        'RUN npm ci --omit=dev',
        'COPY . .',
        'EXPOSE 3000',
        'USER node',
        'CMD ["npm","start"]',
      ]);

      final custom = buildDockerfile(
        const DockerfileOptions(
          baseImage: 'python:3.12-slim',
          workDirectory: '/srv/app',
          dependencyFiles: 'requirements.txt',
          installCommand: 'pip install -r requirements.txt',
          exposePort: 8000,
          startCommand: 'python -c "print(1)"',
          user: '',
        ),
      );
      expect(custom, contains('FROM python:3.12-slim'));
      expect(custom, contains('WORKDIR /srv/app'));
      expect(custom, contains('COPY requirements.txt ./'));
      expect(custom, contains('RUN pip install -r requirements.txt'));
      expect(custom, contains('EXPOSE 8000'));
      expect(custom, isNot(contains('USER ')));
      expect(custom, contains('CMD ["python","-c","print(1)"]'));

      final minimal = buildDockerfile(
        const DockerfileOptions(
          dependencyFiles: '',
          installCommand: '',
          startCommand: '',
          user: '',
        ),
      );
      expect(
        minimal,
        'FROM node:20-alpine\nWORKDIR /app\nCOPY . .\nEXPOSE 3000',
      );
      expect(splitDockerCommand('npm start'), ['npm', 'start']);
      expect(splitDockerCommand("python -c 'print(1 2)'"), [
        'python',
        '-c',
        'print(1 2)',
      ]);
      expect(() => splitDockerCommand('npm "start'), throwsArgumentError);
    });

    test('validates Dockerfile options', () {
      expect(
        () => buildDockerfile(const DockerfileOptions(baseImage: '')),
        throwsArgumentError,
      );
      expect(
        () => buildDockerfile(const DockerfileOptions(baseImage: 'node image')),
        throwsArgumentError,
      );
      expect(
        () => buildDockerfile(const DockerfileOptions(workDirectory: 'app')),
        throwsArgumentError,
      );
      expect(
        () =>
            buildDockerfile(const DockerfileOptions(workDirectory: '/my app')),
        throwsArgumentError,
      );
      expect(
        () => buildDockerfile(const DockerfileOptions(dependencyFiles: 'a\nb')),
        throwsArgumentError,
      );
      expect(
        () => buildDockerfile(const DockerfileOptions(installCommand: 'a\nb')),
        throwsArgumentError,
      );
      expect(
        () => buildDockerfile(const DockerfileOptions(exposePort: 0)),
        throwsArgumentError,
      );
      expect(
        () => buildDockerfile(const DockerfileOptions(exposePort: 65536)),
        throwsArgumentError,
      );
      expect(
        () => buildDockerfile(const DockerfileOptions(startCommand: 'a\nb')),
        throwsArgumentError,
      );
      expect(
        () => buildDockerfile(const DockerfileOptions(user: 'bad user')),
        throwsArgumentError,
      );
      expect(
        () => buildDockerfile(const DockerfileOptions(startCommand: 'npm "')),
        throwsArgumentError,
      );
    });
  });

  group('Text Similarity Calculator', () {
    test('computes Levenshtein distance and similarity options', () {
      final result = compareTextSimilarity('kitten', 'sitting');
      expect(result.distance, 3);
      expect(result.maxLength, 7);
      expect(result.similarity, closeTo(4 / 7, 1e-9));
      expect(result.similarityLabel, '57.1%');
      final same = compareTextSimilarity('abc', 'abc');
      expect(same.distance, 0);
      expect(same.similarity, 1);
      expect(same.maxLength, 3);
      final empty = compareTextSimilarity('', '');
      expect(empty.distance, 0);
      expect(empty.similarity, 1);
      expect(empty.maxLength, 0);
      final emptyOne = compareTextSimilarity('', 'abc');
      expect(emptyOne.distance, 3);
      expect(emptyOne.similarity, 0);
      expect(emptyOne.maxLength, 3);
      final caseSensitive = compareTextSimilarity('Hello', 'hello');
      expect(caseSensitive.distance, 1);
      expect(
        compareTextSimilarity('Hello', 'hello', ignoreCase: true).distance,
        0,
      );
      final untrimmed = compareTextSimilarity(' a ', 'a');
      expect(untrimmed.distance, 2);
      expect(untrimmed.similarity, closeTo(1 / 3, 1e-9));
      final trimmed = compareTextSimilarity(' a ', 'a', trimWhitespace: true);
      expect(trimmed.distance, 0);
      expect(trimmed.similarity, 1);
      expect(compareTextSimilarity('abc', 'xyz').similarity, 0);
    });

    test('validates text similarity input length', () {
      final long = List<String>.filled(5001, 'a').join();
      expect(() => compareTextSimilarity(long, 'a'), throwsArgumentError);
      expect(() => compareTextSimilarity('a', long), throwsArgumentError);
    });
  });

  group('Image Chroma Key', () {
    test('removes pixels near the target color and preserves others', () {
      final source = img.Image(width: 4, height: 1, numChannels: 4);
      source.setPixelRgba(0, 0, 0, 255, 0, 255);
      source.setPixelRgba(1, 0, 10, 240, 5, 200);
      source.setPixelRgba(2, 0, 255, 0, 0, 128);
      source.setPixelRgba(3, 0, 10, 20, 30, 0);
      final exact = ImageChromaKey.apply(
        source,
        targetR: 0,
        targetG: 255,
        targetB: 0,
        tolerance: 0,
      );
      expect(exact.getPixel(0, 0).a.toInt(), 0);
      expect(exact.getPixel(0, 0).r.toInt(), 0);
      final near = exact.getPixel(1, 0);
      expect(near.r.toInt(), 10);
      expect(near.g.toInt(), 240);
      expect(near.b.toInt(), 5);
      expect(near.a.toInt(), 200);
      final red = exact.getPixel(2, 0);
      expect(red.r.toInt(), 255);
      expect(red.a.toInt(), 128);
      final transparent = exact.getPixel(3, 0);
      expect(transparent.r.toInt(), 10);
      expect(transparent.a.toInt(), 0);

      final lenient = ImageChromaKey.apply(
        source,
        targetR: 0,
        targetG: 255,
        targetB: 0,
        tolerance: 0.1,
      );
      expect(lenient.getPixel(1, 0).a.toInt(), 0);
      expect(lenient.getPixel(1, 0).g.toInt(), 0);
      expect(lenient.getPixel(2, 0).r.toInt(), 255);
      expect(lenient.getPixel(2, 0).a.toInt(), 128);
    });

    test('encodes chroma key images and validates options', () {
      final source = img.Image(width: 2, height: 2, numChannels: 4);
      for (var y = 0; y < 2; y++) {
        source.setPixelRgba(0, y, 0, 255, 0, 255);
        source.setPixelRgba(1, y, 255, 0, 0, 255);
      }
      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final pngOut = ImageChromaKey.applyBytes(
        pngBytes,
        targetR: 0,
        targetG: 255,
        targetB: 0,
        tolerance: 0,
      );
      final decoded = img.decodePng(pngOut)!;
      expect(decoded.getPixel(0, 0).a.toInt(), 0);
      expect(decoded.getPixel(1, 0).r.toInt(), 255);
      expect(decoded.getPixel(1, 0).a.toInt(), 255);

      final jpgOut = ImageChromaKey.applyBytes(
        pngBytes,
        targetR: 0,
        targetG: 255,
        targetB: 0,
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      final decodedJpg = img.decodeJpg(jpgOut)!;
      expect(decodedJpg.width, 2);
      expect(decodedJpg.height, 2);

      expect(
        () => ImageChromaKey.apply(source, targetR: -1, targetG: 0, targetB: 0),
        throwsArgumentError,
      );
      expect(
        () =>
            ImageChromaKey.apply(source, targetR: 0, targetG: 256, targetB: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageChromaKey.apply(
          source,
          targetR: 0,
          targetG: 255,
          targetB: 0,
          tolerance: -0.1,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageChromaKey.apply(
          source,
          targetR: 0,
          targetG: 255,
          targetB: 0,
          tolerance: 1.1,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageChromaKey.apply(
          source,
          targetR: 0,
          targetG: 255,
          targetB: 0,
          tolerance: double.nan,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageChromaKey.applyBytes(
          Uint8List.fromList([1, 2, 3]),
          targetR: 0,
          targetG: 255,
          targetB: 0,
        ),
        throwsFormatException,
      );
      expect(
        () => ImageChromaKey.applyBytes(
          pngBytes,
          targetR: 0,
          targetG: 255,
          targetB: 0,
          outputFormat: 'bmp',
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageChromaKey.applyBytes(
          pngBytes,
          targetR: 0,
          targetG: 255,
          targetB: 0,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageChromaKey.applyBytes(
          pngBytes,
          targetR: 0,
          targetG: 255,
          targetB: 0,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('GitHub Badge Generator', () {
    test('builds badge URLs, Markdown, and HTML with options', () {
      expect(
        buildBadgeSnippet(const BadgeOptions()),
        '![build](https://img.shields.io/badge/build-passing-brightgreen?style=flat)',
      );
      expect(
        buildBadgeSnippet(const BadgeOptions(format: 'url')),
        'https://img.shields.io/badge/build-passing-brightgreen?style=flat',
      );
      const custom = BadgeOptions(
        label: 'build status',
        message: '95% passing',
        color: '#2ea44f',
        style: 'for-the-badge',
        logo: 'github',
        logoColor: 'white',
        link: 'https://example.com',
        format: 'markdown',
      );
      expect(
        buildBadgeSnippet(custom),
        '[![build status](https://img.shields.io/badge/build_status-95%25_passing-2ea44f?style=for-the-badge&logo=github&logoColor=white)](https://example.com)',
      );
      const html = BadgeOptions(
        label: 'docs',
        message: 'latest',
        color: 'blue',
        style: 'flat-square',
        logo: 'gitbook',
        logoColor: 'white',
        link: 'https://example.com/docs',
        format: 'html',
      );
      expect(
        buildBadgeSnippet(html),
        '<a href="https://example.com/docs"><img alt="docs" src="https://img.shields.io/badge/docs-latest-blue?style=flat-square&amp;logo=gitbook&amp;logoColor=white"></a>',
      );
      expect(
        buildBadgeSnippet(const BadgeOptions(format: 'html')),
        '<img alt="build" src="https://img.shields.io/badge/build-passing-brightgreen?style=flat">',
      );
    });

    test('validates badge options', () {
      expect(
        () => buildBadgeSnippet(const BadgeOptions(label: '')),
        throwsArgumentError,
      );
      expect(
        () => buildBadgeSnippet(const BadgeOptions(message: '')),
        throwsArgumentError,
      );
      expect(
        () => buildBadgeSnippet(const BadgeOptions(label: 'bad[badge]')),
        throwsArgumentError,
      );
      expect(
        () => buildBadgeSnippet(const BadgeOptions(color: 'red color')),
        throwsArgumentError,
      );
      expect(
        () => buildBadgeSnippet(const BadgeOptions(color: '#')),
        throwsArgumentError,
      );
      expect(
        () => buildBadgeSnippet(const BadgeOptions(style: 'rounded')),
        throwsArgumentError,
      );
      expect(
        () => buildBadgeSnippet(const BadgeOptions(logo: 'bad logo')),
        throwsArgumentError,
      );
      expect(
        () => buildBadgeSnippet(const BadgeOptions(logoColor: 'bad color')),
        throwsArgumentError,
      );
      expect(
        () => buildBadgeSnippet(const BadgeOptions(link: 'ftp://example.com')),
        throwsArgumentError,
      );
      expect(
        () => buildBadgeSnippet(const BadgeOptions(link: 'https://a b')),
        throwsArgumentError,
      );
      expect(
        () => buildBadgeSnippet(const BadgeOptions(format: 'rst')),
        throwsArgumentError,
      );
      expect(
        () => buildBadgeSnippet(const BadgeOptions(label: 'a\nb')),
        throwsArgumentError,
      );
    });
  });
  group('Docker Compose Generator', () {
    test('builds Docker Compose YAML with services and options', () {
      const options = DockerComposeOptions(
        serviceName: 'app',
        image: 'node:20-alpine',
        containerName: 'my-app',
        ports: ['3000:3000', '127.0.0.1:9229:9229'],
        volumes: ['./data:/data:ro', 'cache:/cache'],
        environment: ['NODE_ENV=production', 'GREETING=Hello world'],
        restart: 'always',
      );
      final yaml = buildDockerCompose(options);
      expect(yaml.split('\n').first, 'services:');
      expect(yaml, contains('  app:\n    image: node:20-alpine'));
      expect(yaml, contains('    container_name: my-app'));
      expect(yaml, contains('    restart: always'));
      expect(
        yaml,
        contains(
          '    ports:\n      - "3000:3000"\n      - "127.0.0.1:9229:9229"',
        ),
      );
      expect(
        yaml,
        contains(
          '    volumes:\n      - "./data:/data:ro"\n      - "cache:/cache"',
        ),
      );
      expect(
        yaml,
        contains(
          '    environment:\n      - "NODE_ENV=production"\n      - "GREETING=Hello world"',
        ),
      );
      final minimal = buildDockerCompose(
        const DockerComposeOptions(
          serviceName: 'web',
          image: 'nginx:latest',
          containerName: '',
          ports: [],
          volumes: [],
          environment: [],
          restart: '',
        ),
      );
      expect(minimal, 'services:\n  web:\n    image: nginx:latest');
      expect(
        buildDockerCompose(const DockerComposeOptions(ports: ['80'])),
        contains('- "80"'),
      );
      expect(
        buildDockerCompose(const DockerComposeOptions(ports: ['80/udp'])),
        contains('- "80/udp"'),
      );
    });

    test('validates Docker Compose options', () {
      expect(
        () => buildDockerCompose(const DockerComposeOptions(serviceName: '')),
        throwsArgumentError,
      );
      expect(
        () => buildDockerCompose(
          const DockerComposeOptions(serviceName: 'bad name'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDockerCompose(const DockerComposeOptions(image: '')),
        throwsArgumentError,
      );
      expect(
        () => buildDockerCompose(
          const DockerComposeOptions(image: 'nginx latest'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDockerCompose(
          const DockerComposeOptions(containerName: 'bad name'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDockerCompose(
          const DockerComposeOptions(restart: 'sometimes'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDockerCompose(const DockerComposeOptions(ports: ['abc'])),
        throwsArgumentError,
      );
      expect(
        () => buildDockerCompose(const DockerComposeOptions(ports: ['8080:'])),
        throwsArgumentError,
      );
      expect(
        () => buildDockerCompose(const DockerComposeOptions(ports: ['0:80'])),
        throwsArgumentError,
      );
      expect(
        () => buildDockerCompose(
          const DockerComposeOptions(ports: ['8080:70000']),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDockerCompose(
          const DockerComposeOptions(ports: ['8080/http']),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDockerCompose(const DockerComposeOptions(volumes: [''])),
        throwsArgumentError,
      );
      expect(
        () => buildDockerCompose(const DockerComposeOptions(volumes: ['data'])),
        throwsArgumentError,
      );
      expect(
        () =>
            buildDockerCompose(const DockerComposeOptions(volumes: [':data'])),
        throwsArgumentError,
      );
      expect(
        () => buildDockerCompose(
          const DockerComposeOptions(environment: ['NOEQUALS']),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDockerCompose(
          const DockerComposeOptions(environment: ['1BAD=x']),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDockerCompose(
          const DockerComposeOptions(environment: ['A=x\nB=y']),
        ),
        throwsArgumentError,
      );
    });
  });

  group('Character Frequency Analyzer', () {
    test('counts character frequencies, categories, and options', () {
      final stats = analyzeCharacterFrequencies('aAb a!');
      expect(stats.totalCharacters, 6);
      expect(stats.uniqueCharacters, 5);
      expect(stats.letterCount, 4);
      expect(stats.digitCount, 0);
      expect(stats.whitespaceCount, 1);
      expect(stats.symbolCount, 1);
      expect(stats.frequencies.first.character, 'a');
      expect(stats.frequencies.first.count, 2);
      expect(stats.frequencies.first.percentage, closeTo(2 / 6 * 100, 1e-9));
      expect(stats.frequencies.map((entry) => entry.character).toList(), [
        'a',
        ' ',
        '!',
        'A',
        'b',
      ]);
      final ignoreCase = analyzeCharacterFrequencies(
        'aAb a!',
        ignoreCase: true,
      );
      expect(ignoreCase.totalCharacters, 6);
      expect(ignoreCase.uniqueCharacters, 4);
      expect(ignoreCase.frequencies.first.character, 'a');
      expect(ignoreCase.frequencies.first.count, 3);
      expect(ignoreCase.frequencies.first.percentage, closeTo(50, 1e-9));
      final noWhitespace = analyzeCharacterFrequencies(
        'aAb a!',
        ignoreWhitespace: true,
      );
      expect(noWhitespace.totalCharacters, 5);
      expect(noWhitespace.uniqueCharacters, 4);
      expect(noWhitespace.whitespaceCount, 0);
      expect(noWhitespace.letterCount, 4);
      expect(noWhitespace.symbolCount, 1);
      final empty = analyzeCharacterFrequencies('');
      expect(empty.totalCharacters, 0);
      expect(empty.uniqueCharacters, 0);
      expect(empty.frequencies, isEmpty);
      expect(characterFrequencyLabel(' '), '(space)');
      expect(characterFrequencyLabel('\t'), '\\t');
      expect(characterFrequencyLabel('\n'), '\\n');
      expect(characterFrequencyLabel('a'), 'a');
    });

    test('validates character frequency input length', () {
      final long = List<String>.filled(200001, 'a').join();
      expect(() => analyzeCharacterFrequencies(long), throwsArgumentError);
    });
  });

  group('Image Spotlight Blur', () {
    test('keeps center sharp and blurs outside the focus ellipse', () {
      final source = img.Image(width: 9, height: 9, numChannels: 4);
      for (var y = 0; y < 9; y++) {
        for (var x = 0; x < 9; x++) {
          source.setPixelRgba(x, y, 100, 100, 100, 255);
        }
      }
      source.setPixelRgba(4, 4, 200, 20, 40, 255);
      final output = ImageSpotlightBlur.apply(
        source,
        focusRadius: 0.05,
        blurRadius: 2,
        feather: 0,
      );
      final center = output.getPixel(4, 4);
      expect(center.r.toInt(), 200);
      expect(center.g.toInt(), 20);
      expect(center.b.toInt(), 40);
      expect(center.a.toInt(), 255);
      final outside = output.getPixel(6, 4);
      expect(outside.r.toInt(), 104);
      expect(outside.g.toInt(), 97);
      expect(outside.b.toInt(), 98);
      expect(outside.a.toInt(), 255);
    });

    test('encodes spotlight-blurred images and validates options', () {
      final source = img.Image(width: 4, height: 4, numChannels: 4);
      for (var y = 0; y < 4; y++) {
        for (var x = 0; x < 4; x++) {
          source.setPixelRgba(x, y, 100, 150, 200, 255);
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final pngOut = ImageSpotlightBlur.applyBytes(
        pngBytes,
        focusRadius: 0.35,
        blurRadius: 2,
        feather: 0.15,
      );
      final decoded = img.decodePng(pngOut)!;
      expect(decoded.width, 4);
      expect(decoded.height, 4);
      final jpgOut = ImageSpotlightBlur.applyBytes(
        pngBytes,
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      final decodedJpg = img.decodeJpg(jpgOut)!;
      expect(decodedJpg.width, 4);
      expect(decodedJpg.height, 4);

      expect(
        () => ImageSpotlightBlur.apply(source, focusRadius: 0.04),
        throwsArgumentError,
      );
      expect(
        () => ImageSpotlightBlur.apply(source, focusRadius: 0.96),
        throwsArgumentError,
      );
      expect(
        () => ImageSpotlightBlur.apply(source, focusRadius: double.nan),
        throwsArgumentError,
      );
      expect(
        () => ImageSpotlightBlur.apply(source, blurRadius: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageSpotlightBlur.apply(source, blurRadius: 51),
        throwsArgumentError,
      );
      expect(
        () => ImageSpotlightBlur.apply(source, feather: -0.1),
        throwsArgumentError,
      );
      expect(
        () => ImageSpotlightBlur.apply(source, feather: 0.6),
        throwsArgumentError,
      );
      expect(
        () => ImageSpotlightBlur.apply(source, feather: double.nan),
        throwsArgumentError,
      );
      expect(
        () => ImageSpotlightBlur.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageSpotlightBlur.applyBytes(pngBytes, outputFormat: 'bmp'),
        throwsArgumentError,
      );
      expect(
        () => ImageSpotlightBlur.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageSpotlightBlur.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Timecode Converter', () {
    test('converts seconds and HH:MM:SS:FF timecode', () {
      expect(secondsToTimecode(0, fps: 24), '00:00:00:00');
      expect(secondsToTimecode(1, fps: 24), '00:00:01:00');
      expect(secondsToTimecode(0.5, fps: 24), '00:00:00:12');
      expect(secondsToTimecode(3600, fps: 30), '01:00:00:00');
      expect(secondsToTimecode(3661.52, fps: 25), '01:01:01:13');
      final parsed = parseTimecode('01:01:01:13', fps: 25);
      expect(parsed.hours, 1);
      expect(parsed.minutes, 1);
      expect(parsed.seconds, 1);
      expect(parsed.frames, 13);
      expect(parsed.framesPerSecond, 25);
      expect(parsed.totalFrames, 91538);
      expect(parsed.secondsValue, closeTo(3661.52, 1e-9));
      expect(secondsToTimecode(parsed.secondsValue, fps: 25), '01:01:01:13');
      final parsed24 = parseTimecode('00:00:01:00', fps: 24);
      expect(parsed24.totalFrames, 24);
      expect(parsed24.secondsValue, 1);
      expect(
        parseTimecode('100:00:00:00', fps: 24).totalFrames,
        100 * 24 * 3600,
      );
    });

    test('validates timecode frame rates and inputs', () {
      expect(() => secondsToTimecode(-1), throwsArgumentError);
      expect(() => secondsToTimecode(double.nan), throwsArgumentError);
      expect(() => secondsToTimecode(360000), throwsArgumentError);
      expect(() => secondsToTimecode(1, fps: 13), throwsArgumentError);
      expect(() => parseTimecode('00:00:01', fps: 25), throwsFormatException);
      expect(() => parseTimecode('1:2:3:4', fps: 25), throwsFormatException);
      expect(
        () => parseTimecode('00:60:00:00', fps: 25),
        throwsFormatException,
      );
      expect(
        () => parseTimecode('00:00:60:00', fps: 25),
        throwsFormatException,
      );
      expect(
        () => parseTimecode('00:00:00:25', fps: 24),
        throwsFormatException,
      );
      expect(() => parseTimecode('', fps: 25), throwsFormatException);
      expect(() => parseTimecode('01:01:01:13', fps: 13), throwsArgumentError);
    });
  });
  group('Makefile Generator', () {
    test('builds Makefile with phony targets and tab recipes', () {
      final content = buildMakefile(const MakefileOptions());
      expect(
        content,
        startsWith(
          'SHELL := /bin/bash\n\n.PHONY: install build test lint clean\n\n',
        ),
      );
      expect(content, contains('install:\n\tnpm install'));
      expect(content, contains('build:\n\tnpm run build'));
      expect(content, contains('test:\n\tnpm test'));
      expect(content, contains('lint:\n\tnpm run lint'));
      expect(content, contains('clean:\n\trm -rf build dist'));
      final custom = buildMakefile(
        const MakefileOptions(
          useBash: false,
          installCommand: '',
          buildCommand: 'make compile',
          testCommand: 'ctest',
          lintCommand: '',
          cleanCommand: 'rm -rf out',
        ),
      );
      expect(custom, startsWith('.PHONY: build test clean\n\n'));
      expect(custom, contains('build:\n\tmake compile'));
      expect(custom, contains('test:\n\tctest'));
      expect(custom, contains('clean:\n\trm -rf out'));
      expect(custom, isNot(contains('install:')));
      expect(custom, isNot(contains('lint:')));
    });

    test('validates Makefile commands', () {
      expect(
        () => buildMakefile(
          const MakefileOptions(
            installCommand: '',
            buildCommand: '',
            testCommand: '',
            lintCommand: '',
            cleanCommand: '',
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildMakefile(
          const MakefileOptions(buildCommand: 'npm run\nbuild'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildMakefile(const MakefileOptions(testCommand: 'a\rb')),
        throwsArgumentError,
      );
    });
  });

  group('Whitespace Visualizer', () {
    test('visualizes spaces, tabs, and line endings with toggles', () {
      expect(visualizeWhitespace('a b\t\nc'), 'a·b→↵\nc');
      expect(visualizeWhitespace('a b\t\nc', showSpaces: false), 'a b→↵\nc');
      expect(visualizeWhitespace('a b\t\nc', showTabs: false), 'a·b\t↵\nc');
      expect(
        visualizeWhitespace('a b\t\nc', showLineEndings: false),
        'a·b→\nc',
      );
      expect(visualizeWhitespace('a\r\nb'), 'a↵\nb');
      expect(visualizeWhitespace('é😀'), 'é😀');
      expect(visualizeWhitespace(''), '');
      final counts = countWhitespace('a b\t\t\r\nc  ');
      expect(counts.spaces, 3);
      expect(counts.tabs, 2);
      expect(counts.lineBreaks, 1);
      final emptyCounts = countWhitespace('');
      expect(emptyCounts.spaces, 0);
      expect(emptyCounts.tabs, 0);
      expect(emptyCounts.lineBreaks, 0);
    });

    test('validates whitespace input length', () {
      final long = List<String>.filled(200001, ' ').join();
      expect(() => visualizeWhitespace(long), throwsArgumentError);
    });
  });

  group('Image Aspect Pad', () {
    test('pads images to target aspect ratios with background', () {
      final source = img.Image(width: 4, height: 4, numChannels: 4);
      for (var y = 0; y < 4; y++) {
        for (var x = 0; x < 4; x++) {
          source.setPixelRgba(x, y, x * 10, y * 20, 50, 255);
        }
      }
      final padded = ImageAspectPad.apply(
        source,
        aspect: const ImageAspectRatioValue(16, 9),
        backgroundR: 250,
        backgroundG: 240,
        backgroundB: 230,
      );
      expect(padded.width, 7);
      expect(padded.height, 4);
      final background = padded.getPixel(0, 0);
      expect(background.r.toInt(), 250);
      expect(background.g.toInt(), 240);
      expect(background.b.toInt(), 230);
      expect(background.a.toInt(), 255);
      final topLeft = padded.getPixel(1, 0);
      expect(topLeft.r.toInt(), 0);
      expect(topLeft.g.toInt(), 0);
      expect(topLeft.b.toInt(), 50);
      final bottomRight = padded.getPixel(4, 3);
      expect(bottomRight.r.toInt(), 30);
      expect(bottomRight.g.toInt(), 60);
      expect(bottomRight.b.toInt(), 50);
      expect(padded.getPixel(5, 0).r.toInt(), 250);

      final tall = img.Image(width: 2, height: 4, numChannels: 4);
      for (var y = 0; y < 4; y++) {
        for (var x = 0; x < 2; x++) {
          tall.setPixelRgba(x, y, 0, 0, 255, 255);
        }
      }
      final square = ImageAspectPad.apply(
        tall,
        aspect: const ImageAspectRatioValue(1, 1),
        backgroundR: 0,
        backgroundG: 0,
        backgroundB: 0,
      );
      expect(square.width, 4);
      expect(square.height, 4);

      final semi = img.Image(width: 1, height: 1, numChannels: 4);
      semi.setPixelRgba(0, 0, 255, 0, 0, 128);
      final composited = ImageAspectPad.apply(
        semi,
        aspect: const ImageAspectRatioValue(2, 1),
        backgroundR: 255,
        backgroundG: 255,
        backgroundB: 255,
      );
      expect(composited.width, 2);
      expect(composited.height, 1);
      final blended = composited.getPixel(0, 0);
      expect(blended.r.toInt(), 255);
      expect(blended.g.toInt(), 127);
      expect(blended.b.toInt(), 127);
      expect(blended.a.toInt(), 255);
      expect(composited.getPixel(1, 0).r.toInt(), 255);

      expect(parseImageAspectRatio('16:9').width, 16);
      expect(parseImageAspectRatio('16:9').height, 9);
      expect(parseImageAspectRatio('16:9').ratio, closeTo(16 / 9, 1e-9));
      expect(parseImageAspectRatio('4/5').width, 4);
      expect(parseImageAspectRatio('1x1').width, 1);
    });

    test('encodes padded images and validates options', () {
      final source = img.Image(width: 4, height: 4, numChannels: 4);
      for (var y = 0; y < 4; y++) {
        for (var x = 0; x < 4; x++) {
          source.setPixelRgba(x, y, 100, 150, 200, 255);
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(source));
      final pngOut = ImageAspectPad.applyBytes(pngBytes);
      final decoded = img.decodePng(pngOut)!;
      expect(decoded.width, 7);
      expect(decoded.height, 4);
      final jpgOut = ImageAspectPad.applyBytes(
        pngBytes,
        outputFormat: 'jpg',
        jpegQuality: 90,
      );
      final decodedJpg = img.decodeJpg(jpgOut)!;
      expect(decodedJpg.width, 7);
      expect(decodedJpg.height, 4);

      expect(() => parseImageAspectRatio('16'), throwsFormatException);
      expect(() => parseImageAspectRatio('abc'), throwsFormatException);
      expect(() => parseImageAspectRatio('0:1'), throwsArgumentError);
      expect(() => parseImageAspectRatio('16:0'), throwsArgumentError);
      expect(() => parseImageAspectRatio('10001:1'), throwsArgumentError);
      expect(
        () => ImageAspectPad.apply(
          source,
          aspect: const ImageAspectRatioValue(0, 1),
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageAspectPad.apply(source, backgroundR: -1),
        throwsArgumentError,
      );
      expect(
        () => ImageAspectPad.apply(source, backgroundG: 256),
        throwsArgumentError,
      );
      expect(
        () => ImageAspectPad.apply(source, backgroundB: -1),
        throwsArgumentError,
      );
      expect(
        () => ImageAspectPad.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
      expect(
        () => ImageAspectPad.applyBytes(pngBytes, outputFormat: 'bmp'),
        throwsArgumentError,
      );
      expect(
        () => ImageAspectPad.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageAspectPad.applyBytes(
          pngBytes,
          outputFormat: 'jpg',
          jpegQuality: 101,
        ),
        throwsArgumentError,
      );
    });
  });

  group('XOR Cipher', () {
    test('encodes and decodes XOR text in hex and Base64', () {
      expect(encodeXorText('hello', 'key'), '030015070a');
      expect(encodeXorText('hello', 'key', format: 'base64'), 'AwAVBwo=');
      expect(decodeXorText('030015070a', 'key'), 'hello');
      expect(decodeXorText('AwAVBwo=', 'key', format: 'base64'), 'hello');
      const text = 'Dexor offline tools 🚀';
      final hex = encodeXorText(text, 's3cr3t');
      expect(decodeXorText(hex, 's3cr3t'), text);
      final b64 = encodeXorText(text, 's3cr3t', format: 'base64');
      expect(decodeXorText(b64, 's3cr3t', format: 'base64'), text);
      expect(encodeXorText('', 'key'), '');
      expect(decodeXorText('', 'key'), '');
      expect(decodeXorText('03 00 15 07 0a', 'key'), 'hello');
    });

    test('validates XOR cipher input', () {
      expect(() => encodeXorText('a', ''), throwsArgumentError);
      expect(() => decodeXorText('00', ''), throwsArgumentError);
      expect(
        () => encodeXorText('a', 'k', format: 'binary'),
        throwsArgumentError,
      );
      expect(
        () => decodeXorText('00', 'k', format: 'binary'),
        throwsArgumentError,
      );
      expect(() => decodeXorText('123', 'k'), throwsFormatException);
      expect(() => decodeXorText('zz', 'k'), throwsFormatException);
      expect(
        () => decodeXorText('!!!', 'k', format: 'base64'),
        throwsFormatException,
      );
      expect(() => decodeXorText('ff', 'k'), throwsFormatException);
    });
  });

  group('Git Config Generator', () {
    test('generates gitconfig sections and aliases', () {
      final config = buildGitConfig(const GitConfigOptions());
      expect(
        config,
        contains('[user]\n\tname = Ada Lovelace\n\temail = ada@example.com'),
      );
      expect(config, contains('[init]\n\tdefaultBranch = main'));
      expect(config, contains('[pull]\n\trebase = true'));
      expect(config, contains('[core]\n\teditor = code --wait'));
      expect(config, contains('[color]\n\tui = auto'));
      expect(
        config,
        contains('[alias]\n\tco = checkout\n\tst = status\n\tlg = '),
      );
      expect(config, endsWith('\n'));

      final custom = buildGitConfig(
        const GitConfigOptions(
          userName: 'Grace Hopper',
          userEmail: 'grace@navy.mil',
          defaultBranch: 'trunk',
          editor: 'vim',
          pullRebase: false,
          colorUi: false,
          aliases: '  ci = commit -m "x"  \n\n',
        ),
      );
      expect(custom, contains('[init]\n\tdefaultBranch = trunk'));
      expect(custom, contains('[pull]\n\trebase = false'));
      expect(custom, contains('[core]\n\teditor = vim'));
      expect(custom, isNot(contains('[color]')));
      expect(custom, contains('[alias]\n\tci = commit -m "x"'));

      final noAliases = buildGitConfig(const GitConfigOptions(aliases: '  \n'));
      expect(noAliases, isNot(contains('[alias]')));
    });

    test('validates gitconfig fields', () {
      expect(
        () => buildGitConfig(const GitConfigOptions(userName: '  ')),
        throwsArgumentError,
      );
      expect(
        () => buildGitConfig(const GitConfigOptions(userName: 'a\nb')),
        throwsArgumentError,
      );
      expect(
        () => buildGitConfig(const GitConfigOptions(userEmail: '')),
        throwsArgumentError,
      );
      expect(
        () => buildGitConfig(const GitConfigOptions(userEmail: 'not-an-email')),
        throwsArgumentError,
      );
      expect(
        () => buildGitConfig(const GitConfigOptions(defaultBranch: '')),
        throwsArgumentError,
      );
      expect(
        () => buildGitConfig(const GitConfigOptions(defaultBranch: 'a b')),
        throwsArgumentError,
      );
      expect(
        () => buildGitConfig(const GitConfigOptions(editor: '')),
        throwsArgumentError,
      );
      expect(
        () => buildGitConfig(const GitConfigOptions(editor: 'vim\nnow')),
        throwsArgumentError,
      );
      expect(
        () => buildGitConfig(const GitConfigOptions(aliases: 'broken')),
        throwsArgumentError,
      );
      expect(
        () => buildGitConfig(const GitConfigOptions(aliases: 'co =')),
        throwsArgumentError,
      );
      expect(
        () => buildGitConfig(const GitConfigOptions(aliases: 'bad name = x')),
        throwsArgumentError,
      );
    });
  });

  group('Markdown Escaper', () {
    test('escapes and unescapes Markdown punctuation', () {
      expect(
        escapeMarkdown('Hello *world* [link](x) # title'),
        r'Hello \*world\* \[link\]\(x\) \# title',
      );
      expect(
        unescapeMarkdown(r'Hello \*world\* \[link\]\(x\) \# title'),
        'Hello *world* [link](x) # title',
      );
      const text =
          r'Price: $5.00 (50% off) | `code` ~strike~ > quote - item + add';
      expect(unescapeMarkdown(escapeMarkdown(text)), text);
      expect(escapeMarkdown('plain text 123 😀'), 'plain text 123 😀');
      expect(escapeMarkdown(''), '');
      expect(unescapeMarkdown(''), '');
      expect(unescapeMarkdown(r'a\\b'), r'a\b');
      expect(unescapeMarkdown('no escapes here'), 'no escapes here');
      expect(unescapeMarkdown('trail\\'), 'trail\\');
    });

    test('validates Markdown input length', () {
      final long = List<String>.filled(200001, 'a').join();
      expect(() => escapeMarkdown(long), throwsArgumentError);
      expect(() => unescapeMarkdown(long), throwsArgumentError);
    });
  });

  group('Image Pixel Sort', () {
    test('sorts rows and columns by channel or luminance', () {
      final source = img.Image(width: 3, height: 1, numChannels: 4);
      source.setPixelRgba(0, 0, 200, 10, 10, 10);
      source.setPixelRgba(1, 0, 50, 250, 50, 80);
      source.setPixelRgba(2, 0, 100, 100, 100, 200);
      final byRed = ImagePixelSort.apply(source, sortBy: 'red');
      expect(byRed.getPixel(0, 0).r.toInt(), 50);
      expect(byRed.getPixel(1, 0).r.toInt(), 100);
      expect(byRed.getPixel(2, 0).r.toInt(), 200);
      expect(byRed.getPixel(0, 0).a.toInt(), 80);
      expect(byRed.getPixel(1, 0).a.toInt(), 200);
      expect(byRed.getPixel(2, 0).a.toInt(), 10);

      final byLuminance = ImagePixelSort.apply(source);
      expect(byLuminance.getPixel(0, 0).r.toInt(), 200);
      expect(byLuminance.getPixel(1, 0).r.toInt(), 100);
      expect(byLuminance.getPixel(2, 0).r.toInt(), 50);
      expect(byLuminance.getPixel(2, 0).g.toInt(), 250);

      final descending = ImagePixelSort.apply(
        source,
        sortBy: 'red',
        ascending: false,
      );
      expect(descending.getPixel(0, 0).r.toInt(), 200);
      expect(descending.getPixel(1, 0).r.toInt(), 100);
      expect(descending.getPixel(2, 0).r.toInt(), 50);

      final tie = img.Image(width: 2, height: 1, numChannels: 4);
      tie.setPixelRgba(0, 0, 100, 1, 1, 11);
      tie.setPixelRgba(1, 0, 100, 2, 2, 22);
      final stable = ImagePixelSort.apply(tie, sortBy: 'red');
      expect(stable.getPixel(0, 0).a.toInt(), 11);
      expect(stable.getPixel(1, 0).g.toInt(), 2);

      final column = img.Image(width: 1, height: 3, numChannels: 4);
      column.setPixelRgba(0, 0, 3, 0, 0, 255);
      column.setPixelRgba(0, 1, 1, 0, 0, 255);
      column.setPixelRgba(0, 2, 2, 0, 0, 255);
      final vertical = ImagePixelSort.apply(
        column,
        direction: 'vertical',
        sortBy: 'red',
      );
      expect(vertical.getPixel(0, 0).r.toInt(), 1);
      expect(vertical.getPixel(0, 1).r.toInt(), 2);
      expect(vertical.getPixel(0, 2).r.toInt(), 3);
      final horizontal = ImagePixelSort.apply(column, sortBy: 'red');
      expect(horizontal.getPixel(0, 0).r.toInt(), 3);
      expect(horizontal.getPixel(0, 1).r.toInt(), 1);
      expect(horizontal.getPixel(0, 2).r.toInt(), 2);
    });

    test('encodes pixel-sorted images and validates options', () {
      final source = img.Image(width: 2, height: 2, numChannels: 4);
      source.setPixelRgba(0, 0, 20, 200, 30, 255);
      source.setPixelRgba(1, 0, 200, 20, 30, 255);
      source.setPixelRgba(0, 1, 100, 100, 100, 128);
      source.setPixelRgba(1, 1, 10, 10, 10, 255);
      final pngSource = Uint8List.fromList(img.encodePng(source));
      final pngOutput = ImagePixelSort.applyBytes(pngSource, sortBy: 'green');
      final decodedPng = img.decodeImage(pngOutput);
      expect(decodedPng, isNotNull);
      expect(decodedPng!.width, 2);
      expect(decodedPng.getPixel(0, 0).g.toInt(), 20);
      expect(decodedPng.getPixel(1, 0).g.toInt(), 200);

      final jpgOutput = ImagePixelSort.applyBytes(
        pngSource,
        direction: 'vertical',
        sortBy: 'blue',
        outputFormat: 'jpg',
        jpegQuality: 80,
      );
      final decodedJpg = img.decodeImage(jpgOutput);
      expect(decodedJpg, isNotNull);
      expect(decodedJpg!.width, 2);

      expect(
        () => ImagePixelSort.apply(source, direction: 'diagonal'),
        throwsArgumentError,
      );
      expect(
        () => ImagePixelSort.apply(source, sortBy: 'alpha'),
        throwsArgumentError,
      );
      expect(
        () => ImagePixelSort.applyBytes(pngSource, outputFormat: 'gif'),
        throwsArgumentError,
      );
      expect(
        () => ImagePixelSort.applyBytes(
          pngSource,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImagePixelSort.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('Fraction Converter', () {
    test('converts decimals to simplified fractions and back', () {
      final threeQuarters = decimalToFraction(0.75);
      expect(threeQuarters.numerator, 3);
      expect(threeQuarters.denominator, 4);
      expect(threeQuarters.label, '3/4');
      expect(threeQuarters.decimal, closeTo(0.75, 1e-12));
      expect(threeQuarters.toString(), '3/4');
      expect(decimalToFraction(1.25).label, '5/4');
      expect(decimalToFraction(-0.5).label, '-1/2');
      expect(decimalToFraction(3.0).label, '3');
      expect(decimalToFraction(0).label, '0');
      expect(
        decimalToFraction(0.333333333333, maxDenominator: 1000).label,
        '1/3',
      );
      expect(decimalToFraction(0.1, maxDenominator: 10).label, '1/10');
      expect(decimalToFraction(0.125, maxDenominator: 100).label, '1/8');
      expect(decimalToFraction(2.5, maxDenominator: 2).label, '5/2');
      expect(decimalToFraction(0.5, maxDenominator: 100).label, '1/2');
      expect(decimalToFraction(0.6, maxDenominator: 5).label, '3/5');

      expect(parseFraction('6/8').label, '3/4');
      expect(parseFraction('-6/8').label, '-3/4');
      expect(parseFraction('6/-8').label, '-3/4');
      expect(parseFraction(' 1 / 2 ').label, '1/2');
      expect(parseFraction('4').label, '4');
      expect(parseFraction('0/5').label, '0');
      expect(parseFraction('-0/5').label, '0');
      expect(parseFraction('7/14').label, '1/2');
      expect(fractionToDecimal(parseFraction('3/4')), 0.75);

      expect(formatFractionDecimal(0.75), '0.75');
      expect(formatFractionDecimal(1.0), '1');
      expect(formatFractionDecimal(1 / 3), '0.3333333333');
      expect(formatFractionDecimal(-0.125), '-0.125');
      expect(formatFractionDecimal(0.0), '0');
      expect(formatFractionDecimal(1.23, maxDecimals: 4), '1.23');
      expect(formatFractionDecimal(1 / 3, maxDecimals: 4), '0.3333');
    });

    test('validates fraction input and parameters', () {
      expect(() => parseFraction(''), throwsFormatException);
      expect(() => parseFraction('abc'), throwsFormatException);
      expect(() => parseFraction('1/2/3'), throwsFormatException);
      expect(() => parseFraction('1.5/2'), throwsFormatException);
      expect(() => parseFraction('1/0'), throwsFormatException);
      expect(() => simplifyFraction(1, 0), throwsFormatException);
      expect(() => decimalToFraction(double.nan), throwsArgumentError);
      expect(() => decimalToFraction(double.infinity), throwsArgumentError);
      expect(
        () => decimalToFraction(0.5, maxDenominator: 0),
        throwsArgumentError,
      );
      expect(
        () => decimalToFraction(0.5, maxDenominator: 1000001),
        throwsArgumentError,
      );
      expect(
        () => fractionToDecimal(const FractionValue(1, 0)),
        throwsArgumentError,
      );
      expect(() => formatFractionDecimal(double.nan), throwsArgumentError);
      expect(
        () => formatFractionDecimal(0.5, maxDecimals: -1),
        throwsArgumentError,
      );
      expect(
        () => formatFractionDecimal(0.5, maxDecimals: 16),
        throwsArgumentError,
      );
    });
  });

  group('Database Connection URI Builder', () {
    test('builds PostgreSQL, MySQL, and SQLite URIs', () {
      expect(
        buildDatabaseConnectionUri(const DatabaseConnectionOptions()),
        'postgresql://postgres@localhost:5432/app?sslmode=prefer',
      );
      final custom = buildDatabaseConnectionUri(
        const DatabaseConnectionOptions(
          host: 'db.example.com',
          port: 6543,
          username: 'app user',
          password: 'p@ss:/ word',
          database: 'my_app',
          sslMode: 'verify-full',
        ),
      );
      expect(
        custom,
        'postgresql://app%20user:p%40ss%3A%2F%20word@db.example.com:6543/'
        'my_app?sslmode=verify-full',
      );
      expect(
        buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(
            engine: 'mysql',
            host: '127.0.0.1',
            port: 3306,
            username: 'root',
            password: 'secret',
            database: 'shop',
            sslMode: 'disabled',
          ),
        ),
        'mysql://root:secret@127.0.0.1:3306/shop?ssl-mode=DISABLED',
      );
      expect(
        buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(
            engine: 'mysql',
            username: 'report',
            password: '',
            database: 'analytics',
            sslMode: 'required',
          ),
        ),
        'mysql://report@localhost:5432/analytics?ssl-mode=REQUIRED',
      );
      expect(
        buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(
            engine: 'sqlite',
            database: 'data/app db.sqlite',
            username: '',
          ),
        ),
        'sqlite:///data/app%20db.sqlite',
      );
      expect(
        buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(
            engine: 'sqlite',
            database: '/tmp/dexor.db',
          ),
        ),
        'sqlite:////tmp/dexor.db',
      );
      expect(
        buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(
            host: '2001:db8::1',
            sslMode: 'disable',
          ),
        ),
        'postgresql://postgres@[2001:db8::1]:5432/app?sslmode=disable',
      );
      expect(
        buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(
            host: '[::1]',
            engine: 'mysql',
            port: 3306,
            sslMode: 'preferred',
          ),
        ),
        'mysql://postgres@[::1]:3306/app?ssl-mode=PREFERRED',
      );
    });

    test('validates connection URI fields', () {
      expect(
        () => buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(engine: 'oracle'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(host: ''),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(host: 'bad host'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(host: 'host/path'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(port: 0),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(port: 65536),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(username: '  '),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(database: ''),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(database: 'bad db'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(database: 'a/b'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(sslMode: 'required'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(engine: 'mysql', sslMode: 'prefer'),
        ),
        throwsArgumentError,
      );
      expect(
        () => buildDatabaseConnectionUri(
          const DatabaseConnectionOptions(
            engine: 'sqlite',
            database: 'bad?path',
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('Line Range Extractor', () {
    test('extracts and removes line ranges with step and numbering', () {
      const text = 'a\nb\nc\nd\ne\nf\n';
      final keep = extractLineRange(text, startLine: 2, endLine: 5, step: 2);
      expect(keep.output, 'b\nd');
      expect(keep.totalLines, 6);
      expect(keep.selectedLines, 2);
      expect(keep.startLine, 2);
      expect(keep.endLine, 5);

      final numbered = extractLineRange(
        'alpha\nbeta\ngamma\ndelta',
        startLine: 2,
        endLine: 4,
        numberLines: true,
      );
      expect(numbered.output, '2: beta\n3: gamma\n4: delta');

      final removed = extractLineRange(
        'a\nb\nc\nd\ne',
        startLine: 2,
        endLine: 4,
        mode: 'remove',
      );
      expect(removed.output, 'a\ne');
      expect(removed.selectedLines, 3);
      expect(removed.totalLines, 5);

      final removedStep = extractLineRange(
        'a\nb\nc\nd\ne',
        startLine: 2,
        endLine: 5,
        step: 2,
        mode: 'remove',
      );
      expect(removedStep.output, 'a\nc\ne');
      expect(removedStep.selectedLines, 2);

      expect(extractLineRange('a\nb', startLine: 2, endLine: 99).output, 'b');
      expect(extractLineRange('a\nb', startLine: 5, endLine: 9).output, '');
      expect(
        extractLineRange(
          'a\nb',
          startLine: 5,
          endLine: 9,
          mode: 'remove',
        ).output,
        'a\nb',
      );
      expect(
        extractLineRange('a\r\nb\r\nc\r\n', startLine: 2, endLine: 2).output,
        'b',
      );
      final empty = extractLineRange('', startLine: 1, endLine: 1);
      expect(empty.output, '');
      expect(empty.totalLines, 0);
      expect(empty.selectedLines, 0);
    });

    test('validates line range options', () {
      expect(
        () => extractLineRange('a', startLine: 0, endLine: 1),
        throwsArgumentError,
      );
      expect(
        () => extractLineRange('a', startLine: 2, endLine: 1),
        throwsArgumentError,
      );
      expect(
        () => extractLineRange('a', startLine: 1, endLine: 1, step: 0),
        throwsArgumentError,
      );
      expect(
        () => extractLineRange('a', startLine: 1, endLine: 1, step: 1000001),
        throwsArgumentError,
      );
      expect(
        () => extractLineRange('a', startLine: 1, endLine: 1, mode: 'drop'),
        throwsArgumentError,
      );
      final long = List<String>.filled(500001, 'a').join();
      expect(
        () => extractLineRange(long, startLine: 1, endLine: 1),
        throwsArgumentError,
      );
    });
  });

  group('Image Tilt-Shift', () {
    test('keeps focus band sharp and blurs surroundings', () {
      final source = img.Image(width: 5, height: 5, numChannels: 4);
      for (var y = 0; y < 5; y++) {
        for (var x = 0; x < 5; x++) {
          final value = x == 2 ? 255 : 0;
          source.setPixelRgba(x, y, value, value, value, 255);
        }
      }
      final horizontal = ImageTiltShift.apply(
        source,
        focusPosition: 0.5,
        focusWidth: 0.2,
        blurRadius: 1,
      );
      expect(horizontal.getPixel(2, 0).r.toInt(), closeTo(85, 1));
      expect(horizontal.getPixel(2, 2).r.toInt(), 255);
      expect(horizontal.getPixel(0, 2).r.toInt(), 0);
      expect(horizontal.getPixel(2, 2).a.toInt(), 255);
      expect(horizontal.getPixel(2, 4).r.toInt(), closeTo(85, 1));

      final topFocus = ImageTiltShift.apply(
        source,
        focusPosition: 0,
        focusWidth: 0.2,
        blurRadius: 1,
      );
      expect(topFocus.getPixel(2, 0).r.toInt(), 255);
      expect(topFocus.getPixel(2, 4).r.toInt(), lessThan(255));

      final vertical = ImageTiltShift.apply(
        source,
        focusWidth: 0.2,
        blurRadius: 1,
        verticalBand: true,
      );
      expect(vertical.getPixel(2, 0).r.toInt(), 255);
      expect(vertical.getPixel(2, 4).r.toInt(), 255);
      expect(vertical.getPixel(0, 0).r.toInt(), 0);
      expect(vertical.getPixel(1, 0).r.toInt(), greaterThan(0));
      expect(vertical.getPixel(1, 0).r.toInt(), lessThan(255));
    });

    test('encodes tilt-shift images and validates options', () {
      final source = img.Image(width: 6, height: 6, numChannels: 4);
      for (var y = 0; y < 6; y++) {
        for (var x = 0; x < 6; x++) {
          source.setPixelRgba(x, y, x * 40, y * 40, 100, 255);
        }
      }
      final pngSource = Uint8List.fromList(img.encodePng(source));
      final pngOutput = ImageTiltShift.applyBytes(
        pngSource,
        focusWidth: 0.3,
        blurRadius: 2,
      );
      final decodedPng = img.decodeImage(pngOutput);
      expect(decodedPng, isNotNull);
      expect(decodedPng!.width, 6);
      expect(decodedPng.height, 6);

      final jpgOutput = ImageTiltShift.applyBytes(
        pngSource,
        outputFormat: 'jpg',
        jpegQuality: 80,
      );
      final decodedJpg = img.decodeImage(jpgOutput);
      expect(decodedJpg, isNotNull);
      expect(decodedJpg!.width, 6);

      expect(
        () => ImageTiltShift.apply(source, focusPosition: -0.1),
        throwsArgumentError,
      );
      expect(
        () => ImageTiltShift.apply(source, focusPosition: 1.1),
        throwsArgumentError,
      );
      expect(
        () => ImageTiltShift.apply(source, focusWidth: 0.04),
        throwsArgumentError,
      );
      expect(
        () => ImageTiltShift.apply(source, focusWidth: 1.1),
        throwsArgumentError,
      );
      expect(
        () => ImageTiltShift.apply(source, blurRadius: 0),
        throwsArgumentError,
      );
      expect(
        () => ImageTiltShift.apply(source, blurRadius: 51),
        throwsArgumentError,
      );
      expect(
        () => ImageTiltShift.applyBytes(pngSource, outputFormat: 'gif'),
        throwsArgumentError,
      );
      expect(
        () => ImageTiltShift.applyBytes(
          pngSource,
          outputFormat: 'jpg',
          jpegQuality: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => ImageTiltShift.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('Percentage Calculator', () {
    test('calculates percentages, ratios, changes, and reverse values', () {
      expect(percentageOf(15, 200), 30);
      expect(percentageOf(12.5, 80), 10);
      expect(percentageOf(-10, 50), -5);
      expect(percentageOf(0, 100), 0);
      expect(whatPercentOf(45, 200), 22.5);
      expect(whatPercentOf(200, 200), 100);
      expect(whatPercentOf(-25, 100), -25);
      expect(percentageChange(80, 100), 25);
      expect(percentageChange(100, 80), -20);
      expect(percentageChange(50, 50), 0);
      expect(percentageChange(-100, -50), 50);
      expect(reversePercentage(80, 25), 320);
      expect(reversePercentage(30, 15), 200);
      expect(reversePercentage(-50, 25), -200);

      expect(formatPercentageNumber(30), '30');
      expect(formatPercentageNumber(22.5), '22.5');
      expect(formatPercentageNumber(1 / 3), '0.333333');
      expect(formatPercentageNumber(1 / 3, maxDecimals: 4), '0.3333');
      expect(formatPercentageNumber(1.230000), '1.23');
      expect(formatPercentageNumber(0), '0');
      expect(formatPercentageNumber(-0.0), '0');
      expect(formatPercentageNumber(12.0), '12');
      expect(formatPercentageNumber(100, maxDecimals: 0), '100');
    });

    test('validates percentage inputs', () {
      expect(() => percentageOf(double.nan, 1), throwsArgumentError);
      expect(() => percentageOf(1, double.infinity), throwsArgumentError);
      expect(() => whatPercentOf(1, 0), throwsArgumentError);
      expect(() => whatPercentOf(double.nan, 2), throwsArgumentError);
      expect(() => percentageChange(0, 10), throwsArgumentError);
      expect(() => percentageChange(1, double.infinity), throwsArgumentError);
      expect(() => reversePercentage(10, 0), throwsArgumentError);
      expect(() => reversePercentage(double.nan, 2), throwsArgumentError);
      expect(() => formatPercentageNumber(double.nan), throwsArgumentError);
      expect(
        () => formatPercentageNumber(1, maxDecimals: -1),
        throwsArgumentError,
      );
      expect(
        () => formatPercentageNumber(1, maxDecimals: 13),
        throwsArgumentError,
      );
    });
  });
}
