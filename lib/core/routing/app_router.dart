import 'package:flutter/material.dart';

import 'package:dexor/core/registry/tool_registry.dart';
import 'package:dexor/features/home/home_screen.dart';
import 'package:dexor/features/preferences/preferences_screen.dart';
import 'package:dexor/features/tools/tool_placeholder_screen.dart';
import 'package:dexor/features/developer_tools/json_formatter/json_formatter_screen.dart';
import 'package:dexor/features/developer_tools/base64_encoder/base64_screen.dart';
import 'package:dexor/features/developer_tools/uuid_generator/uuid_generator_screen.dart';
import 'package:dexor/features/developer_tools/url_parser/url_parser_screen.dart';
import 'package:dexor/features/text_data/string_hasher/string_hasher_screen.dart';
import 'package:dexor/features/text_data/case_converter/case_converter_screen.dart';
import 'package:dexor/features/text_data/word_counter/word_counter_screen.dart';
import 'package:dexor/features/text_data/lorem_ipsum/lorem_ipsum_screen.dart';
import 'package:dexor/features/encoding_tools/hex_converter/hex_converter_screen.dart';
import 'package:dexor/features/encoding_tools/binary_converter/binary_converter_screen.dart';
import 'package:dexor/features/developer_tools/regex_tester/regex_tester_screen.dart';
import 'package:dexor/features/developer_tools/html_entities/html_entities_screen.dart';
import 'package:dexor/features/developer_tools/jwt_decoder/jwt_decoder_screen.dart';
import 'package:dexor/features/developer_tools/yaml_to_json/yaml_to_json_screen.dart';
import 'package:dexor/features/developer_tools/csv_json/csv_json_screen.dart';
import 'package:dexor/features/developer_tools/json_to_models/json_to_models_screen.dart';
import 'package:dexor/features/developer_tools/xml_formatter/xml_formatter_screen.dart';
import 'package:dexor/features/developer_tools/sql_formatter/sql_formatter_screen.dart';
import 'package:dexor/features/developer_tools/xml_json/xml_json_screen.dart';
import 'package:dexor/features/developer_tools/toml_json/toml_json_screen.dart';
import 'package:dexor/features/developer_tools/css_formatter/css_formatter_screen.dart';
import 'package:dexor/features/developer_tools/html_formatter/html_formatter_screen.dart';
import 'package:dexor/features/developer_tools/jsonpath/jsonpath_screen.dart';
import 'package:dexor/features/developer_tools/json_schema/json_schema_screen.dart';
import 'package:dexor/features/developer_tools/json_diff/json_diff_screen.dart';
import 'package:dexor/features/developer_tools/url_codec/url_codec_screen.dart';
import 'package:dexor/features/developer_tools/json_lines/json_lines_screen.dart';
import 'package:dexor/features/encoding_tools/base85/base85_screen.dart';
import 'package:dexor/features/developer_tools/json_schema_generator/json_schema_generator_screen.dart';
import 'package:dexor/features/developer_tools/csv_sql/csv_sql_screen.dart';
import 'package:dexor/features/developer_tools/mime_types/mime_types_screen.dart';
import 'package:dexor/features/developer_tools/ulid/ulid_screen.dart';
import 'package:dexor/features/developer_tools/semver/semver_screen.dart';
import 'package:dexor/features/developer_tools/curl_converter/curl_converter_screen.dart';
import 'package:dexor/features/audio/mp3_cutter/mp3_cutter_screen.dart';
import 'package:dexor/features/audio/mp3_merger/mp3_merger_screen.dart';
import 'package:dexor/features/audio/mp3_splitter/mp3_splitter_screen.dart';
import 'package:dexor/features/audio/mp3_tag_remover/mp3_tag_remover_screen.dart';
import 'package:dexor/features/audio/mp3_info/mp3_info_screen.dart';
import 'package:dexor/features/audio/mp3_tag_editor/mp3_tag_editor_screen.dart';
import 'package:dexor/features/audio/mp3_cover_art/mp3_cover_art_screen.dart';
import 'package:dexor/features/audio/mp3_looper/mp3_looper_screen.dart';
import 'package:dexor/features/audio/wav_cutter/wav_cutter_screen.dart';
import 'package:dexor/features/audio/wav_merger/wav_merger_screen.dart';
import 'package:dexor/features/audio/wav_splitter/wav_splitter_screen.dart';
import 'package:dexor/features/audio/wav_reverser/wav_reverser_screen.dart';
import 'package:dexor/features/audio/wav_normalizer/wav_normalizer_screen.dart';
import 'package:dexor/features/encoding_tools/base45/base45_screen.dart';
import 'package:dexor/features/developer_tools/env_json/env_json_screen.dart';
import 'package:dexor/features/developer_tools/sql_insert_extractor/sql_insert_extractor_screen.dart';
import 'package:dexor/features/text_data/readability/readability_screen.dart';
import 'package:dexor/features/colors/color_converter/color_converter_screen.dart';
import 'package:dexor/features/audio/wav_channel_converter/wav_channel_converter_screen.dart';
import 'package:dexor/features/audio/wav_silence_trimmer/wav_silence_trimmer_screen.dart';
import 'package:dexor/features/encoding_tools/base91/base91_screen.dart';
import 'package:dexor/features/developer_tools/nanoid/nanoid_screen.dart';
import 'package:dexor/features/developer_tools/http_header_parser/http_header_parser_screen.dart';
import 'package:dexor/features/datetime/date_formatter/date_formatter_screen.dart';
import 'package:dexor/features/audio/wav_fader/wav_fader_screen.dart';
import 'package:dexor/features/developer_tools/yaml_formatter/yaml_formatter_screen.dart';
import 'package:dexor/features/developer_tools/ipv6_subnet/ipv6_subnet_screen.dart';
import 'package:dexor/features/text_data/html_table/html_table_screen.dart';
import 'package:dexor/features/text_data/nato_phonetic/nato_phonetic_screen.dart';
import 'package:dexor/features/audio/wav_bit_depth/wav_bit_depth_screen.dart';
import 'package:dexor/features/developer_tools/graphql_formatter/graphql_formatter_screen.dart';
import 'package:dexor/features/developer_tools/user_agent_parser/user_agent_parser_screen.dart';
import 'package:dexor/features/converters/scientific_notation/scientific_notation_screen.dart';
import 'package:dexor/features/image/image_base64/image_base64_screen.dart';
import 'package:dexor/features/audio/wav_resampler/wav_resampler_screen.dart';
import 'package:dexor/features/developer_tools/chmod_calculator/chmod_calculator_screen.dart';
import 'package:dexor/features/text_data/csv_profiler/csv_profiler_screen.dart';
import 'package:dexor/features/datetime/business_days/business_days_screen.dart';
import 'package:dexor/features/audio/wav_info/wav_info_screen.dart';
import 'package:dexor/features/audio/wav_looper/wav_looper_screen.dart';
import 'package:dexor/features/security/pkce_generator/pkce_generator_screen.dart';
import 'package:dexor/features/converters/css_units/css_unit_converter_screen.dart';
import 'package:dexor/features/audio/wav_mixer/wav_mixer_screen.dart';
import 'package:dexor/features/developer_tools/gitignore_generator/gitignore_generator_screen.dart';
import 'package:dexor/features/converters/aspect_ratio/aspect_ratio_screen.dart';
import 'package:dexor/features/colors/color_mixer/color_mixer_screen.dart';
import 'package:dexor/features/audio/wav_tone_generator/wav_tone_generator_screen.dart';
import 'package:dexor/features/encoding_tools/rail_fence/rail_fence_screen.dart';
import 'package:dexor/features/developer_tools/plist_json/plist_json_screen.dart';
import 'package:dexor/features/converters/download_time/download_time_screen.dart';
import 'package:dexor/features/image/image_metadata_remover/image_metadata_remover_screen.dart';
import 'package:dexor/features/audio/wav_volume/wav_volume_screen.dart';
import 'package:dexor/features/text_data/csv_deduplicator/csv_deduplicator_screen.dart';
import 'package:dexor/features/text_data/text_redactor/text_redactor_screen.dart';
import 'package:dexor/features/colors/color_temperature/color_temperature_screen.dart';
import 'package:dexor/features/developer_tools/ini_json/ini_json_screen.dart';
import 'package:dexor/features/audio/wav_dc_offset/wav_dc_offset_screen.dart';
import 'package:dexor/features/image/image_duotone/image_duotone_screen.dart';
import 'package:dexor/features/image/image_meme/image_meme_screen.dart';
import 'package:dexor/features/audio/wav_waveform/wav_waveform_screen.dart';
import 'package:dexor/features/security/pbkdf2/pbkdf2_screen.dart';
import 'package:dexor/features/text_data/fake_data/fake_data_screen.dart';
import 'package:dexor/features/datetime/work_hours/work_hours_screen.dart';
import 'package:dexor/features/developer_tools/json5_converter/json5_converter_screen.dart';
import 'package:dexor/features/text_data/csv_filter_sort/csv_filter_sort_screen.dart';
import 'package:dexor/features/colors/color_difference/color_difference_screen.dart';
import 'package:dexor/features/audio/wav_echo/wav_echo_screen.dart';
import 'package:dexor/features/image/image_vignette/image_vignette_screen.dart';
import 'package:dexor/features/developer_tools/crc32/crc32_screen.dart';
import 'package:dexor/features/text_data/csv_group_aggregate/csv_group_aggregate_screen.dart';
import 'package:dexor/features/encoding_tools/playfair/playfair_screen.dart';
import 'package:dexor/features/audio/wav_speed/wav_speed_screen.dart';
import 'package:dexor/features/image/image_posterize/image_posterize_screen.dart';
import 'package:dexor/features/developer_tools/json_flatten/json_flatten_screen.dart';
import 'package:dexor/features/security/hotp/hotp_screen.dart';
import 'package:dexor/features/datetime/moon_phase/moon_phase_screen.dart';
import 'package:dexor/features/image/image_edge_detector/image_edge_detector_screen.dart';
import 'package:dexor/features/audio/wav_tremolo/wav_tremolo_screen.dart';
import 'package:dexor/features/developer_tools/json_merge/json_merge_screen.dart';
import 'package:dexor/features/text_data/markdown_table_formatter/markdown_table_formatter_screen.dart';
import 'package:dexor/features/image/image_hue_shift/image_hue_shift_screen.dart';
import 'package:dexor/features/audio/wav_noise_gate/wav_noise_gate_screen.dart';
import 'package:dexor/features/converters/ppi_calculator/ppi_calculator_screen.dart';
import 'package:dexor/features/text_data/csv_transpose/csv_transpose_screen.dart';
import 'package:dexor/features/image/image_threshold/image_threshold_screen.dart';
import 'package:dexor/features/audio/wav_compressor/wav_compressor_screen.dart';
import 'package:dexor/features/security/hmac/hmac_screen.dart';
import 'package:dexor/features/developer_tools/json_patch/json_patch_screen.dart';
import 'package:dexor/features/text_data/bionic_reading/bionic_reading_screen.dart';
import 'package:dexor/features/image/base64_to_image/base64_to_image_screen.dart';
import 'package:dexor/features/image/sharpen/image_sharpen_screen.dart';
import 'package:dexor/features/datetime/week_number/week_number_screen.dart';
import 'package:dexor/features/encoding_tools/vigenere/vigenere_screen.dart';
import 'package:dexor/features/text_data/markdown_table_csv/markdown_table_csv_screen.dart';
import 'package:dexor/features/image/image_levels/image_levels_screen.dart';
import 'package:dexor/features/encoding_tools/data_uri/data_uri_screen.dart';
import 'package:dexor/features/encoding_tools/base62/base62_screen.dart';
import 'package:dexor/features/converters/number_words/number_words_screen.dart';
import 'package:dexor/features/datetime/age_calculator/age_calculator_screen.dart';
import 'package:dexor/features/text_data/text_chunker/text_chunker_screen.dart';
import 'package:dexor/features/converters/unit_converter/unit_converter_screen.dart';
import 'package:dexor/features/converters/roman_numerals/roman_numerals_screen.dart';
import 'package:dexor/features/text_data/markdown_lint/markdown_lint_screen.dart';
import 'package:dexor/features/encoding_tools/quoted_printable/quoted_printable_screen.dart';
import 'package:dexor/features/colors/color_name/color_name_screen.dart';
import 'package:dexor/features/encoding_tools/punycode/punycode_screen.dart';
import 'package:dexor/features/text_data/slug_generator/slug_generator_screen.dart';
import 'package:dexor/features/security/ssh_key_inspector/ssh_key_inspector_screen.dart';
import 'package:dexor/features/developer_tools/http_status/http_status_screen.dart';
import 'package:dexor/features/datetime/cron_builder/cron_builder_screen.dart';
import 'package:dexor/features/image/image_histogram/image_histogram_screen.dart';
import 'package:dexor/features/developer_tools/string_escaper/string_escaper_screen.dart';
import 'package:dexor/features/image/image_stitcher/image_stitcher_screen.dart';
import 'package:dexor/features/security/passphrase/passphrase_screen.dart';
import 'package:dexor/features/developer_tools/subnet_calculator/subnet_calculator_screen.dart';
import 'package:dexor/features/text_data/html_to_markdown/html_to_markdown_screen.dart';
import 'package:dexor/features/image/image_palette/image_palette_screen.dart';
import 'package:dexor/features/developer_tools/jwt_builder/jwt_builder_screen.dart';
import 'package:dexor/features/text_data/markdown_toc/markdown_toc_screen.dart';
import 'package:dexor/features/text_data/word_frequency/word_frequency_screen.dart';
import 'package:dexor/features/image/image_placeholder/image_placeholder_screen.dart';
import 'package:dexor/features/encoding_tools/base58/base58_screen.dart';
import 'package:dexor/features/text_data/markdown_table/markdown_table_screen.dart';
import 'package:dexor/features/image/image_ascii/image_ascii_screen.dart';
import 'package:dexor/features/datetime/date_calculator/date_calculator_screen.dart';
import 'package:dexor/features/text_data/data_extractor/data_extractor_screen.dart';
import 'package:dexor/features/image/image_frame/image_frame_screen.dart';
import 'package:dexor/features/encoding_tools/cipher/cipher_screen.dart';
import 'package:dexor/features/image/image_compare/image_compare_screen.dart';
import 'package:dexor/features/image/barcode_generator/barcode_generator_screen.dart';
import 'package:dexor/features/security/totp/totp_screen.dart';
import 'package:dexor/features/text_data/text_replace/text_replace_screen.dart';
import 'package:dexor/features/image/image_watermark/image_watermark_screen.dart';
import 'package:dexor/features/encoding_tools/base32/base32_screen.dart';
import 'package:dexor/features/text_data/markdown_html/markdown_html_screen.dart';
import 'package:dexor/features/security/file_checksum/file_checksum_screen.dart';
import 'package:dexor/features/image/color_vision/color_vision_screen.dart';
import 'package:dexor/features/encoding_tools/number_base/number_base_converter_screen.dart';
import 'package:dexor/features/image/image_collage/image_collage_screen.dart';
import 'package:dexor/features/image/image_blur/image_blur_screen.dart';
import 'package:dexor/features/text_data/token_generator/token_generator_screen.dart';
import 'package:dexor/features/image/color_picker/color_picker_screen.dart';
import 'package:dexor/features/image/image_resizer/image_resizer_screen.dart';
import 'package:dexor/features/image/image_compressor/image_compressor_screen.dart';
import 'package:dexor/features/image/image_converter/image_converter_screen.dart';
import 'package:dexor/features/image/background_remover/background_remover_screen.dart';
import 'package:dexor/features/image/image_rotator/image_rotator_screen.dart';
import 'package:dexor/features/image/ocr/ocr_screen.dart';
import 'package:dexor/features/image/qr_generator/qr_generator_screen.dart';
import 'package:dexor/features/image/social_media_resizer/social_media_resizer_screen.dart';
import 'package:dexor/features/image/batch_processor/batch_processor_screen.dart';
import 'package:dexor/features/image/image_cropper/image_cropper_screen.dart';
import 'package:dexor/features/image/image_splitter/image_splitter_screen.dart';
import 'package:dexor/features/image/passport_photo/passport_photo_screen.dart';
import 'package:dexor/features/image/transparent_png/transparent_png_screen.dart';
import 'package:dexor/features/image/svg_optimizer/svg_optimizer_screen.dart';
import 'package:dexor/features/image/exif_viewer/exif_viewer_screen.dart';
import 'package:dexor/features/colors/contrast_checker/contrast_checker_screen.dart';
import 'package:dexor/features/colors/palette_generator/palette_generator_screen.dart';
import 'package:dexor/features/datetime/unix_timestamp/unix_timestamp_screen.dart';
import 'package:dexor/features/security/password_strength/password_strength_screen.dart';
import 'package:dexor/features/pdf_tools/pdf_toolkit_models.dart';
import 'package:dexor/features/pdf_tools/document_scanner_screen.dart';
import 'package:dexor/features/pdf_tools/pdf_toolkit_screen.dart';
import 'package:dexor/features/colors/gradient/gradient_screen.dart';
import 'package:dexor/features/colors/tailwind/tailwind_screen.dart';
import 'package:dexor/features/datetime/cron/cron_screen.dart';
import 'package:dexor/features/datetime/timezone/timezone_screen.dart';
import 'package:dexor/features/datetime/duration/duration_screen.dart';
import 'package:dexor/features/developer_tools/diff/diff_screen.dart';
import 'package:dexor/features/encoding_tools/morse/morse_screen.dart';
import 'package:dexor/features/encoding_tools/unicode_escape/unicode_escape_screen.dart';
import 'package:dexor/features/security/certificate_inspector/certificate_inspector_screen.dart';
import 'package:dexor/features/security/crypto_hasher/crypto_hasher_screen.dart';
import 'package:dexor/features/security/password_generator/password_generator_screen.dart';
import 'package:dexor/features/text_data/markdown_preview/markdown_preview_screen.dart';
import 'package:dexor/features/text_data/text_diff/text_diff_screen.dart';
import 'package:dexor/features/text_data/unicode_inspector/unicode_inspector_screen.dart';
import 'package:dexor/features/text_data/line_sorter/line_sorter_screen.dart';
import 'package:dexor/features/image/image_effects/image_effects_screen.dart';
import 'package:dexor/features/image/favicon_generator/favicon_generator_screen.dart';
import 'package:dexor/features/security/basic_auth/basic_auth_screen.dart';
import 'package:dexor/features/developer_tools/html_jsx/html_jsx_screen.dart';
import 'package:dexor/features/developer_tools/box_shadow/box_shadow_screen.dart';
import 'package:dexor/features/datetime/sunrise_sunset/sunrise_sunset_screen.dart';
import 'package:dexor/features/security/secret_scanner/secret_scanner_screen.dart';
import 'package:dexor/features/developer_tools/htaccess_redirect/htaccess_redirect_screen.dart';
import 'package:dexor/features/developer_tools/flexbox/flexbox_screen.dart';
import 'package:dexor/features/developer_tools/text_shadow/text_shadow_screen.dart';
import 'package:dexor/features/developer_tools/ascii_table/ascii_table_screen.dart';
import 'package:dexor/features/image/image_color_tint/image_color_tint_screen.dart';
import 'package:dexor/features/security/password_policy/password_policy_screen.dart';
import 'package:dexor/features/audio/wav_ping_pong_delay/wav_ping_pong_delay_screen.dart';
import 'package:dexor/features/converters/temperature/temperature_screen.dart';
import 'package:dexor/features/developer_tools/css_grid/css_grid_screen.dart';
import 'package:dexor/features/text_data/text_reverser/text_reverser_screen.dart';
import 'package:dexor/features/image/image_curves/image_curves_screen.dart';
import 'package:dexor/features/audio/wav_phase_inverter/wav_phase_inverter_screen.dart';
import 'package:dexor/features/converters/paper_size/paper_size_screen.dart';
import 'package:dexor/features/developer_tools/css_filter/css_filter_screen.dart';
import 'package:dexor/features/security/sri_hash/sri_hash_screen.dart';
import 'package:dexor/features/image/image_median_filter/image_median_filter_screen.dart';
import 'package:dexor/features/audio/wav_balance/wav_balance_screen.dart';
import 'package:dexor/features/converters/time/time_screen.dart';
import 'package:dexor/features/developer_tools/sitemap/sitemap_generator_screen.dart';
import 'package:dexor/features/encoding_tools/base36/base36_screen.dart';
import 'package:dexor/features/image/image_gaussian_blur/image_gaussian_blur_screen.dart';
import 'package:dexor/features/audio/wav_sweep/wav_sweep_screen.dart';
import 'package:dexor/features/security/recovery_codes/recovery_codes_screen.dart';
import 'package:dexor/features/developer_tools/css_keyframes/css_keyframes_screen.dart';
import 'package:dexor/features/text_data/smart_quotes/smart_quotes_screen.dart';
import 'package:dexor/features/image/image_solarize/image_solarize_screen.dart';
import 'package:dexor/features/audio/wav_reverse_reverb/wav_reverse_reverb_screen.dart';
import 'package:dexor/features/converters/flow_rate/flow_rate_screen.dart';
import 'package:dexor/features/security/security_headers/security_headers_screen.dart';
import 'package:dexor/features/text_data/text_repeater/text_repeater_screen.dart';
import 'package:dexor/features/image/image_color_quantizer/image_color_quantizer_screen.dart';
import 'package:dexor/features/audio/wav_stereo_analyzer/wav_stereo_analyzer_screen.dart';
import 'package:dexor/features/converters/density/density_screen.dart';
import 'package:dexor/features/developer_tools/docker_run/docker_run_screen.dart';
import 'package:dexor/features/datetime/countdown/countdown_screen.dart';
import 'package:dexor/features/security/cors_headers/cors_headers_screen.dart';
import 'package:dexor/features/image/image_channel_swap/image_channel_swap_screen.dart';
import 'package:dexor/features/text_data/random_picker/random_picker_screen.dart';
import 'package:dexor/features/developer_tools/nginx_config/nginx_config_screen.dart';
import 'package:dexor/features/text_data/text_align/text_align_screen.dart';
import 'package:dexor/features/image/image_circle_crop/image_circle_crop_screen.dart';
import 'package:dexor/features/audio/wav_dither/wav_dither_screen.dart';
import 'package:dexor/features/datetime/calendar/calendar_screen.dart';
import 'package:dexor/features/developer_tools/gitattributes/gitattributes_screen.dart';
import 'package:dexor/features/text_data/text_line_numberer/text_line_numberer_screen.dart';
import 'package:dexor/features/image/image_reflection/image_reflection_screen.dart';
import 'package:dexor/features/audio/wav_spectrum_analyzer/wav_spectrum_analyzer_screen.dart';
import 'package:dexor/features/converters/iso_duration/iso_duration_screen.dart';
import 'package:dexor/features/developer_tools/systemd_service/systemd_service_screen.dart';
import 'package:dexor/features/text_data/unicode_text_styler/unicode_text_styler_screen.dart';
import 'package:dexor/features/image/image_drop_shadow/image_drop_shadow_screen.dart';
import 'package:dexor/features/audio/wav_silence_inserter/wav_silence_inserter_screen.dart';
import 'package:dexor/features/security/openssl_command/openssl_command_screen.dart';
import 'package:dexor/features/developer_tools/ssh_config/ssh_config_screen.dart';
import 'package:dexor/features/text_data/text_truncator/text_truncator_screen.dart';
import 'package:dexor/features/image/image_color_splash/image_color_splash_screen.dart';
import 'package:dexor/features/audio/wav_envelope_shaper/wav_envelope_shaper_screen.dart';
import 'package:dexor/features/datetime/recurring_dates/recurring_date_screen.dart';
import 'package:dexor/features/developer_tools/dockerignore/dockerignore_screen.dart';
import 'package:dexor/features/text_data/number_extractor/number_extractor_screen.dart';
import 'package:dexor/features/image/image_motion_blur/image_motion_blur_screen.dart';
import 'package:dexor/features/audio/wav_dynamics_analyzer/wav_dynamics_analyzer_screen.dart';
import 'package:dexor/features/security/security_txt/security_txt_screen.dart';
import 'package:dexor/features/developer_tools/dockerfile/dockerfile_screen.dart';
import 'package:dexor/features/text_data/text_similarity/text_similarity_screen.dart';
import 'package:dexor/features/image/image_chroma_key/image_chroma_key_screen.dart';
import 'package:dexor/features/audio/wav_silence_finder/wav_silence_finder_screen.dart';
import 'package:dexor/features/developer_tools/github_badge/github_badge_screen.dart';
import 'package:dexor/features/developer_tools/docker_compose/docker_compose_screen.dart';
import 'package:dexor/features/text_data/character_frequency/character_frequency_screen.dart';
import 'package:dexor/features/image/image_spotlight_blur/image_spotlight_blur_screen.dart';
import 'package:dexor/features/audio/wav_crossfader/wav_crossfader_screen.dart';
import 'package:dexor/features/datetime/timecode/timecode_screen.dart';
import 'package:dexor/features/developer_tools/makefile_generator/makefile_generator_screen.dart';
import 'package:dexor/features/text_data/whitespace_visualizer/whitespace_visualizer_screen.dart';
import 'package:dexor/features/image/image_aspect_pad/image_aspect_pad_screen.dart';
import 'package:dexor/features/audio/wav_pitch_shifter/wav_pitch_shifter_screen.dart';
import 'package:dexor/features/encoding_tools/xor_cipher/xor_cipher_screen.dart';
import 'package:dexor/features/developer_tools/git_config/git_config_screen.dart';
import 'package:dexor/features/text_data/markdown_escaper/markdown_escaper_screen.dart';
import 'package:dexor/features/image/image_pixel_sort/image_pixel_sort_screen.dart';
import 'package:dexor/features/audio/wav_time_stretcher/wav_time_stretcher_screen.dart';
import 'package:dexor/features/converters/fraction_converter/fraction_converter_screen.dart';
import 'package:dexor/features/developer_tools/db_connection_uri/db_connection_uri_screen.dart';
import 'package:dexor/features/text_data/line_range_extractor/line_range_extractor_screen.dart';
import 'package:dexor/features/image/image_tilt_shift/image_tilt_shift_screen.dart';
import 'package:dexor/features/audio/wav_spectrogram/wav_spectrogram_screen.dart';
import 'package:dexor/features/converters/percentage_calculator/percentage_calculator_screen.dart';
import 'package:dexor/features/developer_tools/git_hook/git_hook_screen.dart';
import 'package:dexor/features/text_data/filename_sanitizer/filename_sanitizer_screen.dart';
import 'package:dexor/features/image/image_pencil_sketch/image_pencil_sketch_screen.dart';
import 'package:dexor/features/audio/wav_tempo_detector/wav_tempo_detector_screen.dart';
import 'package:dexor/features/developer_tools/comment_stripper/comment_stripper_screen.dart';
import 'package:dexor/features/developer_tools/systemd_timer/systemd_timer_screen.dart';
import 'package:dexor/features/text_data/unified_diff/unified_diff_screen.dart';
import 'package:dexor/features/image/image_crt_effect/image_crt_effect_screen.dart';
import 'package:dexor/features/audio/wav_key_detector/wav_key_detector_screen.dart';
import 'package:dexor/features/colors/palette_contrast/palette_contrast_screen.dart';
import 'package:dexor/features/developer_tools/kubernetes_manifest/kubernetes_manifest_screen.dart';
import 'package:dexor/features/text_data/template_renderer/template_renderer_screen.dart';
import 'package:dexor/features/image/image_comic_filter/image_comic_filter_screen.dart';
import 'package:dexor/features/encoding_tools/uuencode/uuencode_screen.dart';
import 'package:dexor/features/developer_tools/license_generator/license_generator_screen.dart';
import 'package:dexor/features/developer_tools/commit_validator/commit_validator_screen.dart';
import 'package:dexor/features/text_data/line_length/line_length_screen.dart';
import 'package:dexor/features/image/image_pixel_art/image_pixel_art_screen.dart';
import 'package:dexor/features/security/json_redactor/json_redactor_screen.dart';
import 'package:dexor/features/audio/wav_metronome/wav_metronome_screen.dart';
import 'package:dexor/features/developer_tools/sql_select/sql_select_screen.dart';
import 'package:dexor/features/text_data/sentence_splitter/sentence_splitter_screen.dart';
import 'package:dexor/features/audio/wav_click_remover/wav_click_remover_screen.dart';
import 'package:dexor/features/converters/number_formatter/number_formatter_screen.dart';
import 'package:dexor/features/encoding_tools/affine_cipher/affine_cipher_screen.dart';
import 'package:dexor/features/developer_tools/changelog_generator/changelog_generator_screen.dart';
import 'package:dexor/features/text_data/duplicate_words/duplicate_words_screen.dart';
import 'package:dexor/features/image/image_kaleidoscope/image_kaleidoscope_screen.dart';
import 'package:dexor/features/converters/words_to_number/words_to_number_screen.dart';
import 'package:dexor/features/encoding_tools/baudot/baudot_screen.dart';
import 'package:dexor/features/encoding_tools/bifid/bifid_screen.dart';
import 'package:dexor/features/image/image_fisheye/image_fisheye_screen.dart';
import 'package:dexor/features/text_data/leet_speak/leet_speak_screen.dart';
import 'package:dexor/features/developer_tools/package_json_generator/package_json_generator_screen.dart';
import 'package:dexor/features/audio/wav_de_esser/wav_de_esser_screen.dart';
import 'package:dexor/features/converters/excel_column/excel_column_screen.dart';
import 'package:dexor/features/developer_tools/tsconfig_generator/tsconfig_generator_screen.dart';
import 'package:dexor/features/image/image_wave_distortion/image_wave_distortion_screen.dart';
import 'package:dexor/features/text_data/zalgo_text/zalgo_text_screen.dart';
import 'package:dexor/features/audio/wav_notch_filter/wav_notch_filter_screen.dart';
import 'package:dexor/features/image/image_glitch/image_glitch_screen.dart';
import 'package:dexor/features/developer_tools/mermaid_flowchart/mermaid_flowchart_screen.dart';
import 'package:dexor/features/text_data/anagram_finder/anagram_finder_screen.dart';
import 'package:dexor/features/colors/css_color_extractor/css_color_extractor_screen.dart';
import 'package:dexor/features/audio/wav_stutter/wav_stutter_screen.dart';
import 'package:dexor/features/datetime/ics_event/ics_event_screen.dart';
import 'package:dexor/features/developer_tools/kubernetes_secret/kubernetes_secret_screen.dart';
import 'package:dexor/features/text_data/text_shuffle/text_shuffle_screen.dart';
import 'package:dexor/features/audio/morse_audio/morse_audio_screen.dart';
import 'package:dexor/features/image/image_grid_overlay/image_grid_overlay_screen.dart';
import 'package:dexor/features/encoding_tools/enigma/enigma_screen.dart';
import 'package:dexor/features/converters/iban/iban_screen.dart';
import 'package:dexor/features/text_data/vcard_generator/vcard_generator_screen.dart';
import 'package:dexor/features/developer_tools/sql_create_table/sql_create_table_screen.dart';
import 'package:dexor/features/security/otp_auth_uri/otp_auth_uri_screen.dart';
import 'package:dexor/features/security/card_validator/card_validator_screen.dart';
import 'package:dexor/features/developer_tools/json_to_go/json_to_go_screen.dart';
import 'package:dexor/features/developer_tools/csv_xml/csv_xml_screen.dart';
import 'package:dexor/features/colors/color_blind_palette/color_blind_palette_screen.dart';
import 'package:dexor/features/datetime/ics_parser/ics_parser_screen.dart';
import 'package:dexor/features/audio/mp3_cue_splitter/mp3_cue_splitter_screen.dart';
import 'package:dexor/features/converters/roman_calculator/roman_calculator_screen.dart';
import 'package:dexor/features/image/image_tiler/image_tiler_screen.dart';
import 'package:dexor/features/developer_tools/openapi_endpoints/openapi_endpoints_screen.dart';
import 'package:dexor/features/text_data/html_table_json/html_table_json_screen.dart';
import 'package:dexor/features/encoding_tools/adfgx/adfgx_screen.dart';
import 'package:dexor/features/developer_tools/dockerfile_linter/dockerfile_linter_screen.dart';
import 'package:dexor/features/security/zero_width_stego/zero_width_stego_screen.dart';
import 'package:dexor/features/datetime/biorhythm/biorhythm_screen.dart';
import 'package:dexor/features/converters/chinese_numerals/chinese_numerals_screen.dart';
import 'package:dexor/features/encoding_tools/trifid/trifid_screen.dart';
import 'package:dexor/features/datetime/hijri/hijri_screen.dart';
import 'package:dexor/features/converters/decibel/decibel_screen.dart';
import 'package:dexor/features/developer_tools/mac_address/mac_address_screen.dart';
import 'package:dexor/features/text_data/subtitle_merger/subtitle_merger_screen.dart';
import 'package:dexor/features/encoding_tools/hamming/hamming_screen.dart';
import 'package:dexor/features/security/data_entropy/data_entropy_screen.dart';
import 'package:dexor/features/datetime/maya/maya_screen.dart';
import 'package:dexor/features/converters/tire_size/tire_size_screen.dart';
import 'package:dexor/features/text_data/text_banner/text_banner_screen.dart';
import 'package:dexor/features/developer_tools/shell_linter/shell_linter_screen.dart';
import 'package:dexor/features/text_data/diff_apply/diff_apply_screen.dart';
import 'package:dexor/features/security/xor_cracker/xor_cracker_screen.dart';
import 'package:dexor/features/converters/awg_wire/awg_wire_screen.dart';
import 'package:dexor/features/datetime/japanese_era/japanese_era_screen.dart';
import 'package:dexor/features/security/magic_bytes/magic_bytes_screen.dart';
import 'package:dexor/features/encoding_tools/nihilist/nihilist_screen.dart';
import 'package:dexor/features/converters/screen_size/screen_size_screen.dart';
import 'package:dexor/features/text_data/csv_validator/csv_validator_screen.dart';
import 'package:dexor/features/developer_tools/json_to_rust/json_to_rust_screen.dart';
import 'package:dexor/features/security/hash_identifier/hash_identifier_screen.dart';
import 'package:dexor/features/encoding_tools/base58check/base58check_screen.dart';
import 'package:dexor/features/text_data/html_to_plain/html_to_plain_screen.dart';
import 'package:dexor/features/converters/shoe_size/shoe_size_screen.dart';
import 'package:dexor/features/developer_tools/json_to_python/json_to_python_screen.dart';
import 'package:dexor/features/encoding_tools/utf16/utf16_screen.dart';
import 'package:dexor/features/security/email_header/email_header_screen.dart';
import 'package:dexor/features/developer_tools/openapi_markdown/openapi_markdown_screen.dart';
import 'package:dexor/features/text_data/markdown_latex/markdown_latex_screen.dart';
import 'package:dexor/features/datetime/date_range_overlap/date_range_overlap_screen.dart';
import 'package:dexor/features/text_data/subtitle_shifter/subtitle_shifter_screen.dart';
import 'package:dexor/features/encoding_tools/ieee754/ieee754_screen.dart';
import 'package:dexor/features/colors/oklch/oklch_screen.dart';
import 'package:dexor/features/converters/angle/angle_screen.dart';
import 'package:dexor/features/image/image_histogram_equalizer/image_histogram_equalizer_screen.dart';
import 'package:dexor/features/audio/wav_eq/wav_eq_screen.dart';
import 'package:dexor/features/security/url_safety/url_safety_screen.dart';
import 'package:dexor/features/datetime/zodiac/zodiac_screen.dart';
import 'package:dexor/features/image/image_channel_extractor/image_channel_extractor_screen.dart';
import 'package:dexor/features/encoding_tools/tap_code/tap_code_screen.dart';
import 'package:dexor/features/converters/energy/energy_screen.dart';
import 'package:dexor/features/audio/wav_auto_pan/wav_auto_pan_screen.dart';
import 'package:dexor/features/text_data/markdown_links/markdown_links_screen.dart';
import 'package:dexor/features/audio/wav_vibrato/wav_vibrato_screen.dart';
import 'package:dexor/features/encoding_tools/crockford_base32/crockford_base32_screen.dart';
import 'package:dexor/features/developer_tools/editorconfig/editorconfig_screen.dart';
import 'package:dexor/features/colors/color_shades/color_shades_screen.dart';
import 'package:dexor/features/security/csp_header/csp_header_screen.dart';
import 'package:dexor/features/developer_tools/conventional_commit/conventional_commit_screen.dart';
import 'package:dexor/features/converters/pressure/pressure_screen.dart';
import 'package:dexor/features/text_data/text_summarizer/text_summarizer_screen.dart';
import 'package:dexor/features/image/image_color_balance/image_color_balance_screen.dart';
import 'package:dexor/features/audio/wav_phaser/wav_phaser_screen.dart';
import 'package:dexor/features/converters/speed/speed_screen.dart';
import 'package:dexor/features/text_data/subtitle_converter/subtitle_converter_screen.dart';
import 'package:dexor/features/image/image_invert/image_invert_screen.dart';
import 'package:dexor/features/audio/wav_vocal_remover/wav_vocal_remover_screen.dart';
import 'package:dexor/features/converters/data_size/data_size_screen.dart';
import 'package:dexor/features/image/image_halftone/image_halftone_screen.dart';
import 'package:dexor/features/audio/wav_reverb/wav_reverb_screen.dart';
import 'package:dexor/features/converters/data_rate/data_rate_screen.dart';
import 'package:dexor/features/text_data/markdown_plain/markdown_plain_screen.dart';
import 'package:dexor/features/developer_tools/robots_generator/robots_generator_screen.dart';
import 'package:dexor/features/datetime/meeting_planner/meeting_planner_screen.dart';
import 'package:dexor/features/image/image_channel_mixer/image_channel_mixer_screen.dart';
import 'package:dexor/features/audio/wav_filter/wav_filter_screen.dart';
import 'package:dexor/features/text_data/csv_join/csv_join_screen.dart';
import 'package:dexor/features/developer_tools/json_pointer/json_pointer_screen.dart';
import 'package:dexor/features/encoding_tools/a1z26/a1z26_screen.dart';
import 'package:dexor/features/image/image_color_replacer/image_color_replacer_screen.dart';
import 'package:dexor/features/audio/wav_flanger/wav_flanger_screen.dart';
import 'package:dexor/features/converters/torque/torque_screen.dart';
import 'package:dexor/features/developer_tools/glob_tester/glob_tester_screen.dart';
import 'package:dexor/features/image/image_swirl/image_swirl_screen.dart';
import 'package:dexor/features/audio/wav_limiter/wav_limiter_screen.dart';
import 'package:dexor/features/converters/power/power_screen.dart';
import 'package:dexor/features/security/random_bytes/random_bytes_screen.dart';
import 'package:dexor/features/encoding_tools/braille/braille_screen.dart';
import 'package:dexor/features/image/image_oil_paint/image_oil_paint_screen.dart';
import 'package:dexor/features/audio/wav_stereo_widener/wav_stereo_widener_screen.dart';
import 'package:dexor/features/developer_tools/meta_tags/meta_tags_screen.dart';
import 'package:dexor/features/text_data/csv_merger/csv_merger_screen.dart';
import 'package:dexor/features/developer_tools/shell_quote/shell_quote_screen.dart';
import 'package:dexor/features/encoding_tools/polybius/polybius_screen.dart';
import 'package:dexor/features/image/image_chromatic_aberration/image_chromatic_aberration_screen.dart';
import 'package:dexor/features/audio/wav_chorus/wav_chorus_screen.dart';
import 'package:dexor/features/converters/frequency/frequency_screen.dart';
import 'package:dexor/features/security/shamir_secret_sharing/shamir_secret_sharing_screen.dart';
import 'package:dexor/features/encoding_tools/gray_code/gray_code_screen.dart';
import 'package:dexor/features/image/image_bloom/image_bloom_screen.dart';
import 'package:dexor/features/audio/wav_distortion/wav_distortion_screen.dart';
import 'package:dexor/features/developer_tools/query_string_json/query_string_json_screen.dart';
import 'package:dexor/features/text_data/text_cleaner/text_cleaner_screen.dart';
import 'package:dexor/features/colors/apca_contrast/apca_contrast_screen.dart';
import 'package:dexor/features/datetime/julian_date/julian_date_screen.dart';
import 'package:dexor/features/image/image_noise/image_noise_screen.dart';
import 'package:dexor/features/audio/wav_ring_modulator/wav_ring_modulator_screen.dart';
import 'package:dexor/features/converters/fuel_economy/fuel_economy_screen.dart';
import 'package:dexor/features/encoding_tools/bacon_cipher/bacon_cipher_screen.dart';
import 'package:dexor/features/image/image_dither/image_dither_screen.dart';
import 'package:dexor/features/audio/wav_bitcrusher/wav_bitcrusher_screen.dart';
import 'package:dexor/features/text_data/text_wrapper/text_wrapper_screen.dart';
import 'package:dexor/features/datetime/sleep_cycle/sleep_cycle_screen.dart';
import 'package:dexor/features/converters/cooking_converter/cooking_converter_screen.dart';
import 'package:dexor/features/image/image_emboss/image_emboss_screen.dart';
import 'package:dexor/features/audio/wav_noise_generator/wav_noise_generator_screen.dart';
import 'package:dexor/features/developer_tools/line_endings/line_endings_screen.dart';
import 'package:dexor/features/encoding_tools/bech32/bech32_screen.dart';
import 'package:dexor/features/developer_tools/json_to_kotlin/json_to_kotlin_screen.dart';
import 'package:dexor/features/text_data/csv_markdown/csv_markdown_screen.dart';
import 'package:dexor/features/converters/bitcoin_unit/bitcoin_unit_screen.dart';
import 'package:dexor/features/security/spf_dmarc/spf_dmarc_screen.dart';
import 'package:dexor/features/datetime/hebrew_date/hebrew_date_screen.dart';
import 'package:dexor/features/encoding_tools/bencode/bencode_screen.dart';
import 'package:dexor/features/developer_tools/openapi_curl/openapi_curl_screen.dart';
import 'package:dexor/features/text_data/markdown_bbcode/markdown_bbcode_screen.dart';
import 'package:dexor/features/security/image_lsb/image_lsb_screen.dart';
import 'package:dexor/features/text_data/subtitle_splitter/subtitle_splitter_screen.dart';
import 'package:dexor/features/developer_tools/json_to_csharp/json_to_csharp_screen.dart';
import 'package:dexor/features/security/pem_der/pem_der_screen.dart';
import 'package:dexor/features/encoding_tools/intel_hex/intel_hex_screen.dart';
import 'package:dexor/features/datetime/sidereal_time/sidereal_time_screen.dart';
import 'package:dexor/features/text_data/csv_yaml/csv_yaml_screen.dart';
import 'package:dexor/features/encoding_tools/srecord/srecord_screen.dart';
import 'package:dexor/features/security/tls_cipher/tls_cipher_screen.dart';
import 'package:dexor/features/converters/ring_size/ring_size_screen.dart';
import 'package:dexor/features/datetime/easter_date/easter_date_screen.dart';
import 'package:dexor/features/developer_tools/json_to_java/json_to_java_screen.dart';
import 'package:dexor/features/security/pgp_armor/pgp_armor_screen.dart';
import 'package:dexor/features/encoding_tools/vlq/vlq_screen.dart';
import 'package:dexor/features/datetime/jalali_date/jalali_date_screen.dart';
import 'package:dexor/features/converters/oven_temperature/oven_temperature_screen.dart';
import 'package:dexor/features/developer_tools/json_to_sql_insert/json_to_sql_insert_screen.dart';
import 'package:dexor/features/text_data/markdown_asciidoc/markdown_asciidoc_screen.dart';
import 'package:dexor/features/encoding_tools/cbor/cbor_screen.dart';
import 'package:dexor/features/datetime/ethiopian_date/ethiopian_date_screen.dart';
import 'package:dexor/features/security/file_type_verifier/file_type_verifier_screen.dart';
import 'package:dexor/features/developer_tools/openapi_typescript/openapi_typescript_screen.dart';
import 'package:dexor/features/security/confusable_detector/confusable_detector_screen.dart';
import 'package:dexor/features/encoding_tools/crc/crc_screen.dart';
import 'package:dexor/features/datetime/pregnancy_due_date/pregnancy_due_date_screen.dart';
import 'package:dexor/features/converters/video_bitrate/video_bitrate_screen.dart';
import 'package:dexor/features/text_data/yaml_csv/yaml_csv_screen.dart';
import 'package:dexor/features/audio/dtmf_generator/dtmf_generator_screen.dart';
import 'package:dexor/features/datetime/discord_timestamp/discord_timestamp_screen.dart';
import 'package:dexor/features/developer_tools/regex_explainer/regex_explainer_screen.dart';
import 'package:dexor/features/security/wpa_psk/wpa_psk_screen.dart';
import 'package:dexor/features/text_data/yaml_toml/yaml_toml_screen.dart';
import 'package:dexor/features/developer_tools/json_schema_typescript/json_schema_typescript_screen.dart';
import 'package:dexor/features/encoding_tools/rc4/rc4_screen.dart';
import 'package:dexor/features/audio/midi_note/midi_note_screen.dart';
import 'package:dexor/features/developer_tools/uuid_inspector/uuid_inspector_screen.dart';
import 'package:dexor/features/developer_tools/cidr_merge/cidr_merge_screen.dart';
import 'package:dexor/features/security/jwk_inspector/jwk_inspector_screen.dart';
import 'package:dexor/features/audio/tempo_delay/tempo_delay_screen.dart';
import 'package:dexor/features/text_data/mojibake_fixer/mojibake_fixer_screen.dart';
import 'package:dexor/features/converters/rf_wavelength/rf_wavelength_screen.dart';
import 'package:dexor/features/text_data/git_conflict_resolver/git_conflict_resolver_screen.dart';
import 'package:dexor/features/encoding_tools/xxtea/xxtea_screen.dart';
import 'package:dexor/features/developer_tools/protobuf_decoder/protobuf_decoder_screen.dart';
import 'package:dexor/features/colors/gpl_palette/gpl_palette_screen.dart';
import 'package:dexor/features/audio/room_modes/room_modes_screen.dart';
import 'package:dexor/features/developer_tools/json_to_zod/json_to_zod_screen.dart';
import 'package:dexor/features/text_data/markdown_rst/markdown_rst_screen.dart';
import 'package:dexor/features/encoding_tools/fnv_murmur/fnv_murmur_screen.dart';
import 'package:dexor/features/converters/gear_speed/gear_speed_screen.dart';
import 'package:dexor/features/datetime/coptic_date/coptic_date_screen.dart';
import 'package:dexor/features/encoding_tools/hill_cipher/hill_cipher_screen.dart';
import 'package:dexor/features/text_data/csv_delimiter/csv_delimiter_screen.dart';
import 'package:dexor/features/security/dkim_validator/dkim_validator_screen.dart';
import 'package:dexor/features/colors/wavelength_color/wavelength_color_screen.dart';
import 'package:dexor/features/developer_tools/graphql_typescript/graphql_typescript_screen.dart';
import 'package:dexor/features/text_data/markdown_org/markdown_org_screen.dart';
import 'package:dexor/features/developer_tools/json_schema_zod/json_schema_zod_screen.dart';
import 'package:dexor/features/security/mta_sts/mta_sts_screen.dart';
import 'package:dexor/features/colors/cielab/cielab_screen.dart';
import 'package:dexor/features/audio/midi_inspector/midi_inspector_screen.dart';
import 'package:dexor/features/security/scrypt/scrypt_screen.dart';
import 'package:dexor/features/developer_tools/properties_json/properties_json_screen.dart';
import 'package:dexor/features/developer_tools/css_clamp/css_clamp_screen.dart';
import 'package:dexor/features/image/image_trim/image_trim_screen.dart';
import 'package:dexor/features/encoding_tools/scytale/scytale_screen.dart';
import 'package:dexor/features/developer_tools/json_to_swift/json_to_swift_screen.dart';
import 'package:dexor/features/text_data/markdown_mediawiki/markdown_mediawiki_screen.dart';
import 'package:dexor/features/security/caa_validator/caa_validator_screen.dart';
import 'package:dexor/features/datetime/us_federal_holidays/us_federal_holidays_screen.dart';
import 'package:dexor/features/encoding_tools/autokey/autokey_screen.dart';
import 'package:dexor/features/security/hkdf/hkdf_screen.dart';
import 'package:dexor/features/audio/dtmf_decoder/dtmf_decoder_screen.dart';
import 'package:dexor/features/text_data/subtitle_plain/subtitle_plain_screen.dart';
import 'package:dexor/features/developer_tools/json_to_php/json_to_php_screen.dart';
import 'package:dexor/features/image/image_flatten/image_flatten_screen.dart';
import 'package:dexor/features/text_data/markdown_typst/markdown_typst_screen.dart';
import 'package:dexor/features/encoding_tools/messagepack/messagepack_screen.dart';
import 'package:dexor/features/security/sha3/sha3_screen.dart';
import 'package:dexor/features/developer_tools/json_to_graphql/json_to_graphql_screen.dart';
import 'package:dexor/features/image/image_convolution/image_convolution_screen.dart';
import 'package:dexor/features/developer_tools/json_to_cpp/json_to_cpp_screen.dart';
import 'package:dexor/features/text_data/org_markdown/org_markdown_screen.dart';
import 'package:dexor/features/security/blake2/blake2_screen.dart';
import 'package:dexor/features/datetime/developer_timestamp/developer_timestamp_screen.dart';
import 'package:dexor/features/image/image_overlay/image_overlay_screen.dart';
import 'package:dexor/features/developer_tools/json_to_ruby/json_to_ruby_screen.dart';
import 'package:dexor/features/text_data/asciidoc_markdown/asciidoc_markdown_screen.dart';
import 'package:dexor/features/encoding_tools/chacha20/chacha20_screen.dart';
import 'package:dexor/features/audio/midi_csv/midi_csv_screen.dart';
import 'package:dexor/features/converters/gps_coordinates/gps_coordinates_screen.dart';
import 'package:dexor/features/security_tools/poly1305/poly1305_screen.dart';
import 'package:dexor/features/text_data/rst_markdown/rst_markdown_screen.dart';
import 'package:dexor/features/audio/midi_wav/midi_wav_screen.dart';
import 'package:dexor/features/converters/radiation_units/radiation_units_screen.dart';
import 'package:dexor/features/encoding_tools/gzip/gzip_screen.dart';
import 'package:dexor/features/security_tools/chacha20_poly1305/chacha20_poly1305_screen.dart';
import 'package:dexor/features/text_data/markdown_jira/markdown_jira_screen.dart';
import 'package:dexor/features/audio/midi_writer/midi_writer_screen.dart';
import 'package:dexor/features/converters/weather_comfort/weather_comfort_screen.dart';
import 'package:dexor/features/image/wifi_qr/wifi_qr_screen.dart';
import 'package:dexor/features/converters/dew_point/dew_point_screen.dart';
import 'package:dexor/features/developer_tools/snowflake_id/snowflake_id_screen.dart';
import 'package:dexor/features/audio/midi_transpose/midi_transpose_screen.dart';
import 'package:dexor/features/developer_tools/toml_formatter/toml_formatter_screen.dart';
import 'package:dexor/features/text_data/bbcode_markdown/bbcode_markdown_screen.dart';
import 'package:dexor/features/security_tools/blake3/blake3_screen.dart';
import 'package:dexor/features/converters/resistor_color/resistor_color_screen.dart';
import 'package:dexor/features/converters/gpx_track/gpx_track_screen.dart';
import 'package:dexor/features/encoding_tools/crc_wide/crc_wide_screen.dart';
import 'package:dexor/features/text_data/latex_markdown/latex_markdown_screen.dart';
import 'package:dexor/features/security_tools/ed25519/ed25519_screen.dart';
import 'package:dexor/features/encoding_tools/lz4/lz4_screen.dart';
import 'package:dexor/features/security_tools/argon2id/argon2id_screen.dart';
import 'package:dexor/features/audio/aiff_wav/aiff_wav_screen.dart';
import 'package:dexor/features/image/png_chunks/png_chunks_screen.dart';
import 'package:dexor/features/security_tools/aes_gcm/aes_gcm_screen.dart';
import 'package:dexor/features/audio/flac_metadata/flac_metadata_screen.dart';
import 'package:dexor/features/text_data/xml_yaml/xml_yaml_screen.dart';
import 'package:dexor/features/encoding_tools/asn1_der/asn1_der_screen.dart';
import 'package:dexor/features/image/gif_inspector/gif_inspector_screen.dart';
import 'package:dexor/features/security_tools/bcrypt/bcrypt_screen.dart';
import 'package:dexor/features/text_data/rss_atom/rss_atom_screen.dart';
import 'package:dexor/features/encoding_tools/lzw/lzw_screen.dart';
import 'package:dexor/features/audio/mp4_inspector/mp4_inspector_screen.dart';
import 'package:dexor/features/audio/lrc_lyrics/lrc_lyrics_screen.dart';
import 'package:dexor/features/encoding_tools/huffman/huffman_screen.dart';
import 'package:dexor/features/text_data/ass_srt/ass_srt_screen.dart';
import 'package:dexor/features/image/webp_inspector/webp_inspector_screen.dart';
import 'package:dexor/features/audio/adts_inspector/adts_inspector_screen.dart';
import 'package:dexor/features/developer_tools/tar_inspector/tar_inspector_screen.dart';
import 'package:dexor/features/security_tools/x25519/x25519_screen.dart';
import 'package:dexor/features/audio/ogg_inspector/ogg_inspector_screen.dart';
import 'package:dexor/features/image/tiff_inspector/tiff_inspector_screen.dart';
import 'package:dexor/features/developer_tools/zip_inspector/zip_inspector_screen.dart';
import 'package:dexor/features/text_data/front_matter/front_matter_screen.dart';
import 'package:dexor/features/developer_tools/elf_inspector/elf_inspector_screen.dart';
import 'package:dexor/features/developer_tools/pe_inspector/pe_inspector_screen.dart';
import 'package:dexor/features/developer_tools/java_class_inspector/java_class_inspector_screen.dart';
import 'package:dexor/features/developer_tools/sqlite_inspector/sqlite_inspector_screen.dart';
import 'package:dexor/features/image/ico_inspector/ico_inspector_screen.dart';
import 'package:dexor/features/developer_tools/macho_inspector/macho_inspector_screen.dart';
import 'package:dexor/features/developer_tools/wasm_inspector/wasm_inspector_screen.dart';
import 'package:dexor/features/image/bmp_inspector/bmp_inspector_screen.dart';
import 'package:dexor/features/text_data/mime_email/mime_email_screen.dart';
import 'package:dexor/features/security_tools/sm4/sm4_screen.dart';
import 'package:dexor/features/developer_tools/dex_inspector/dex_inspector_screen.dart';
import 'package:dexor/features/image/jpeg_inspector/jpeg_inspector_screen.dart';
import 'package:dexor/features/security_tools/sm3/sm3_screen.dart';
import 'package:dexor/features/encoding_tools/bson/bson_screen.dart';
import 'package:dexor/features/image/psd_inspector/psd_inspector_screen.dart';
import 'package:dexor/features/developer_tools/axml_inspector/axml_inspector_screen.dart';
import 'package:dexor/features/developer_tools/cfb_inspector/cfb_inspector_screen.dart';
import 'package:dexor/features/text_data/mbox_mailbox/mbox_mailbox_screen.dart';
import 'package:dexor/features/security_tools/fernet/fernet_screen.dart';
import 'package:dexor/features/image/icns_inspector/icns_inspector_screen.dart';
import 'package:dexor/features/developer_tools/bplist_inspector/bplist_inspector_screen.dart';
import 'package:dexor/features/developer_tools/pcap_inspector/pcap_inspector_screen.dart';
import 'package:dexor/features/encoding_tools/nbt_inspector/nbt_inspector_screen.dart';
import 'package:dexor/features/image/qoi_inspector/qoi_inspector_screen.dart';
import 'package:dexor/features/image/tga_inspector/tga_inspector_screen.dart';

class AppRouter {
  const AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final name = settings.name ?? ToolRegistry.homeRoute;

    if (name == ToolRegistry.homeRoute) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HomeScreen(),
      );
    }

    if (name == ToolRegistry.preferencesRoute) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PreferencesScreen(),
      );
    }

    if (name == '/encode/base85') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Base85Screen(),
      );
    }

    if (name == '/dev/json-schema-generator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonSchemaGeneratorScreen(),
      );
    }

    if (name == '/dev/csv-sql') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CsvSqlScreen(),
      );
    }

    if (name == '/dev/mime-types') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MimeTypesScreen(),
      );
    }

    if (name == '/dev/ulid') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UlidScreen(),
      );
    }

    if (name == '/dev/semver') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SemverScreen(),
      );
    }

    if (name == '/dev/curl') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CurlConverterScreen(),
      );
    }

    if (name == '/image/sharpen') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageSharpenScreen(),
      );
    }

    if (name == '/datetime/week-number') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WeekNumberScreen(),
      );
    }

    if (name == '/encode/vigenere') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const VigenereScreen(),
      );
    }

    if (name == '/text/markdown-table-csv') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownTableCsvScreen(),
      );
    }

    if (name == '/image/levels') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageLevelsScreen(),
      );
    }

    if (name == '/encode/data-uri') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DataUriScreen(),
      );
    }

    if (name == '/encode/base62') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Base62Screen(),
      );
    }

    if (name == '/converters/number-words') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const NumberWordsScreen(),
      );
    }

    if (name == '/datetime/age') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AgeCalculatorScreen(),
      );
    }

    if (name == '/text/chunker') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextChunkerScreen(),
      );
    }

    if (name == '/converters/units') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UnitConverterScreen(),
      );
    }

    if (name == '/converters/roman') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RomanNumeralsScreen(),
      );
    }

    if (name == '/text/markdown-lint') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownLintScreen(),
      );
    }

    if (name == '/encode/quoted-printable') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const QuotedPrintableScreen(),
      );
    }

    if (name == '/colors/name') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ColorNameScreen(),
      );
    }

    if (name == '/encode/punycode') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PunycodeScreen(),
      );
    }

    if (name == '/text/slug-generator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SlugGeneratorScreen(),
      );
    }

    if (name == '/security/ssh-key-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SshKeyInspectorScreen(),
      );
    }

    if (name == '/dev/http-status') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HttpStatusScreen(),
      );
    }

    if (name == '/datetime/cron-builder') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CronBuilderScreen(),
      );
    }

    if (name == '/image/histogram') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageHistogramScreen(),
      );
    }

    if (name == '/dev/json-lines') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonLinesScreen(),
      );
    }

    if (name == '/dev/string-escape') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const StringEscaperScreen(),
      );
    }

    if (name == '/image/stitch') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageStitcherScreen(),
      );
    }

    if (name == '/security/passphrase') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PassphraseScreen(),
      );
    }

    if (name == '/dev/url-codec') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UrlCodecScreen(),
      );
    }

    if (name == '/dev/subnet') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SubnetCalculatorScreen(),
      );
    }

    if (name == '/text/html-to-markdown') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HtmlToMarkdownScreen(),
      );
    }

    if (name == '/image/palette') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImagePaletteScreen(),
      );
    }

    if (name == '/dev/json-diff') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonDiffScreen(),
      );
    }

    if (name == '/dev/jwt-builder') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JwtBuilderScreen(),
      );
    }

    if (name == '/text/markdown-toc') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownTocScreen(),
      );
    }

    if (name == '/text/word-frequency') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WordFrequencyScreen(),
      );
    }

    if (name == '/image/placeholder') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImagePlaceholderScreen(),
      );
    }

    if (name == '/dev/json-schema') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonSchemaScreen(),
      );
    }

    if (name == '/encode/base58') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Base58Screen(),
      );
    }

    if (name == '/text/markdown-table') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownTableScreen(),
      );
    }

    if (name == '/image/ascii') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageAsciiScreen(),
      );
    }

    if (name == '/datetime/date-calculator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DateCalculatorScreen(),
      );
    }

    if (name == '/dev/html-formatter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HtmlFormatterScreen(),
      );
    }

    if (name == '/dev/jsonpath') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonPathScreen(),
      );
    }

    if (name == '/text/extract') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DataExtractorScreen(),
      );
    }

    if (name == '/image/border') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageFrameScreen(),
      );
    }

    if (name == '/encode/cipher') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextCipherScreen(),
      );
    }

    if (name == '/dev/toml-json') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TomlJsonScreen(),
      );
    }

    if (name == '/dev/css-formatter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CssFormatterScreen(),
      );
    }

    if (name == '/image/compare') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageCompareScreen(),
      );
    }

    if (name == '/image/barcode') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BarcodeGeneratorScreen(),
      );
    }

    if (name == '/security/totp') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TotpScreen(),
      );
    }

    if (name == '/dev/json-formatter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonFormatterScreen(),
      );
    }

    if (name == '/dev/base64') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Base64Screen(),
      );
    }

    if (name == '/dev/uuid') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UuidGeneratorScreen(),
      );
    }

    if (name == '/dev/url-parser') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UrlParserScreen(),
      );
    }

    if (name == '/text/hasher') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const StringHasherScreen(),
      );
    }

    if (name == '/text/case') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CaseConverterScreen(),
      );
    }

    if (name == '/text/word-count') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WordCounterScreen(),
      );
    }

    if (name == '/text/lorem') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const LoremIpsumScreen(),
      );
    }

    if (name == '/encode/hex') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HexConverterScreen(),
      );
    }

    if (name == '/encode/binary') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BinaryConverterScreen(),
      );
    }

    if (name == '/text/tokens') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TokenGeneratorScreen(),
      );
    }

    if (name == '/dev/regex') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RegexTesterScreen(),
      );
    }

    if (name == '/dev/html-entities') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HtmlEntitiesScreen(),
      );
    }

    if (name == '/dev/jwt') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JwtDecoderScreen(),
      );
    }

    if (name == '/dev/yaml-json') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const YamlJsonScreen(),
      );
    }

    if (name == '/dev/csv-json') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CsvJsonScreen(),
      );
    }

    if (name == '/dev/json-models') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonToModelsScreen(),
      );
    }

    if (name == '/dev/xml-formatter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const XmlFormatterScreen(),
      );
    }

    if (name == '/dev/sql-formatter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SqlFormatterScreen(),
      );
    }

    if (name == '/dev/xml-json') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const XmlJsonScreen(),
      );
    }

    if (name == '/text/replace') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextReplaceScreen(),
      );
    }

    if (name == '/image/watermark') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageWatermarkScreen(),
      );
    }

    if (name == '/encode/base32') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Base32Screen(),
      );
    }

    if (name == '/text/markdown-html') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownHtmlScreen(),
      );
    }

    if (name == '/security/file-checksum') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const FileChecksumScreen(),
      );
    }

    if (name == '/image/color-vision') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ColorVisionScreen(),
      );
    }

    if (name == '/encode/number-base') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const NumberBaseConverterScreen(),
      );
    }

    if (name == '/image/collage') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageCollageScreen(),
      );
    }

    if (name == '/image/blur') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageBlurScreen(),
      );
    }

    if (name == '/image/color-picker') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ColorPickerScreen(),
      );
    }

    if (name == '/image/svg-optimizer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SvgOptimizerScreen(),
      );
    }

    if (name == '/image/exif') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ExifViewerScreen(),
      );
    }

    if (name == '/image/resizer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageResizerScreen(),
      );
    }

    if (name == '/image/compress') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageCompressorScreen(),
      );
    }

    if (name == '/image/convert') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageConverterScreen(),
      );
    }

    if (name == '/image/bg-remover') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BackgroundRemoverScreen(),
      );
    }

    if (name == '/image/rotate') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageRotatorScreen(),
      );
    }

    if (name == '/image/ocr') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const OcrScreen(),
      );
    }

    if (name == '/image/qr') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const QrGeneratorScreen(),
      );
    }

    if (name == '/image/social-resizer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SocialMediaResizerScreen(),
      );
    }

    if (name == '/image/batch') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BatchProcessorScreen(),
      );
    }

    if (name == '/image/cropper') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageCropperScreen(),
      );
    }

    if (name == '/image/splitter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageSplitterScreen(),
      );
    }

    if (name == '/image/passport') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PassportPhotoScreen(),
      );
    }

    if (name == '/image/transparent-png') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TransparentPngScreen(),
      );
    }

    if (name == '/colors/contrast') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ContrastCheckerScreen(),
      );
    }

    if (name == '/colors/palette') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PaletteGeneratorScreen(),
      );
    }

    if (name == '/datetime/unix') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UnixTimestampScreen(),
      );
    }

    if (name == '/security/strength') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PasswordStrengthScreen(),
      );
    }

    if (name == '/pdf/toolkit') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PdfToolkitScreen(initialTool: PdfToolId.create),
      );
    }
    if (name == '/pdf/merge') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PdfToolkitScreen(initialTool: PdfToolId.merge),
      );
    }
    if (name == '/pdf/split') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PdfToolkitScreen(initialTool: PdfToolId.split),
      );
    }
    if (name == '/pdf/rotate') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PdfToolkitScreen(initialTool: PdfToolId.rotate),
      );
    }
    if (name == '/pdf/img-to-pdf') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) =>
            const PdfToolkitScreen(initialTool: PdfToolId.imagesToPdf),
      );
    }
    if (name == '/pdf/to-img') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) =>
            const PdfToolkitScreen(initialTool: PdfToolId.pdfToImages),
      );
    }
    if (name == '/pdf/compress') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PdfToolkitScreen(initialTool: PdfToolId.compress),
      );
    }
    if (name == '/pdf/watermark') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) =>
            const PdfToolkitScreen(initialTool: PdfToolId.textWatermark),
      );
    }
    if (name == '/pdf/extract-text') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) =>
            const PdfToolkitScreen(initialTool: PdfToolId.extractText),
      );
    }
    if (name == '/pdf/scan') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DocumentScannerScreen(),
      );
    }

    if (name == '/colors/gradient') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GradientScreen(),
      );
    }
    if (name == '/colors/tailwind') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TailwindColorsScreen(),
      );
    }
    if (name == '/datetime/cron') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CronScreen(),
      );
    }
    if (name == '/datetime/timezone') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TimezoneScreen(),
      );
    }
    if (name == '/datetime/duration') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DurationScreen(),
      );
    }
    if (name == '/dev/diff') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DiffScreen(),
      );
    }
    if (name == '/encode/morse') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MorseScreen(),
      );
    }
    if (name == '/encode/unicode') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UnicodeEscapeScreen(),
      );
    }
    if (name == '/security/hasher') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CryptoHasherScreen(),
      );
    }
    if (name == '/security/cert') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CertificateInspectorScreen(),
      );
    }
    if (name == '/security/password') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PasswordGeneratorScreen(),
      );
    }
    if (name == '/text/markdown') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownPreviewScreen(),
      );
    }
    if (name == '/text/diff') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextDiffScreen(),
      );
    }
    if (name == '/text/unicode') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UnicodeInspectorScreen(),
      );
    }

    if (name == '/text/lines') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const LineSorterScreen(),
      );
    }

    if (name == '/audio/mp3-cutter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Mp3CutterScreen(),
      );
    }

    if (name == '/audio/mp3-merger') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Mp3MergerScreen(),
      );
    }

    if (name == '/audio/mp3-splitter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Mp3SplitterScreen(),
      );
    }

    if (name == '/audio/mp3-tag-remover') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Mp3TagRemoverScreen(),
      );
    }

    if (name == '/audio/mp3-info') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Mp3InfoScreen(),
      );
    }

    if (name == '/audio/mp3-tag-editor') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Mp3TagEditorScreen(),
      );
    }

    if (name == '/audio/mp3-cover-art') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Mp3CoverArtScreen(),
      );
    }

    if (name == '/audio/mp3-looper') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Mp3LooperScreen(),
      );
    }

    if (name == '/audio/wav-cutter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavCutterScreen(),
      );
    }

    if (name == '/audio/wav-merger') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavMergerScreen(),
      );
    }

    if (name == '/audio/wav-splitter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavSplitterScreen(),
      );
    }

    if (name == '/audio/wav-reverser') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavReverserScreen(),
      );
    }

    if (name == '/audio/wav-normalizer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavNormalizerScreen(),
      );
    }

    if (name == '/encode/base45') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Base45Screen(),
      );
    }

    if (name == '/dev/env-json') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const EnvJsonScreen(),
      );
    }

    if (name == '/dev/sql-insert') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SqlInsertExtractorScreen(),
      );
    }

    if (name == '/text/readability') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ReadabilityScreen(),
      );
    }

    if (name == '/colors/color-converter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ColorConverterScreen(),
      );
    }

    if (name == '/audio/wav-channels') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavChannelConverterScreen(),
      );
    }

    if (name == '/audio/wav-silence') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavSilenceTrimmerScreen(),
      );
    }

    if (name == '/encode/base91') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Base91Screen(),
      );
    }

    if (name == '/dev/nanoid') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const NanoIdScreen(),
      );
    }

    if (name == '/dev/http-headers') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HttpHeaderParserScreen(),
      );
    }

    if (name == '/datetime/date-formatter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DateFormatterScreen(),
      );
    }

    if (name == '/audio/wav-fader') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavFaderScreen(),
      );
    }

    if (name == '/dev/yaml-formatter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const YamlFormatterScreen(),
      );
    }

    if (name == '/dev/ipv6-subnet') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Ipv6SubnetScreen(),
      );
    }

    if (name == '/text/html-table') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HtmlTableScreen(),
      );
    }

    if (name == '/text/nato-phonetic') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const NatoPhoneticScreen(),
      );
    }

    if (name == '/audio/wav-bit-depth') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavBitDepthScreen(),
      );
    }

    if (name == '/dev/graphql') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GraphQlFormatterScreen(),
      );
    }

    if (name == '/dev/user-agent') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UserAgentParserScreen(),
      );
    }

    if (name == '/converters/scientific-notation') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ScientificNotationScreen(),
      );
    }

    if (name == '/image/base64') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageBase64Screen(),
      );
    }

    if (name == '/audio/wav-resampler') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavResamplerScreen(),
      );
    }

    if (name == '/dev/chmod') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ChmodCalculatorScreen(),
      );
    }

    if (name == '/text/csv-profiler') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CsvProfilerScreen(),
      );
    }

    if (name == '/datetime/business-days') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BusinessDaysScreen(),
      );
    }

    if (name == '/audio/wav-info') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavInfoScreen(),
      );
    }

    if (name == '/audio/wav-looper') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavLooperScreen(),
      );
    }

    if (name == '/security/pkce-generator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PkceGeneratorScreen(),
      );
    }

    if (name == '/converters/css-units') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CssUnitConverterScreen(),
      );
    }

    if (name == '/audio/wav-mixer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavMixerScreen(),
      );
    }

    if (name == '/text/bionic-reading') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BionicReadingScreen(),
      );
    }

    if (name == '/image/base64-to-image') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Base64ToImageScreen(),
      );
    }

    if (name == '/dev/gitignore') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GitignoreGeneratorScreen(),
      );
    }

    if (name == '/converters/aspect-ratio') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AspectRatioScreen(),
      );
    }

    if (name == '/colors/color-mixer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ColorMixerScreen(),
      );
    }

    if (name == '/audio/wav-tone-generator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavToneGeneratorScreen(),
      );
    }

    if (name == '/encoding/rail-fence') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RailFenceScreen(),
      );
    }

    if (name == '/dev/plist-json') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PlistJsonScreen(),
      );
    }

    if (name == '/converters/download-time') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DownloadTimeScreen(),
      );
    }

    if (name == '/image/metadata-remover') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageMetadataRemoverScreen(),
      );
    }

    if (name == '/audio/wav-volume') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavVolumeScreen(),
      );
    }

    if (name == '/text/csv-deduplicator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CsvDeduplicatorScreen(),
      );
    }

    if (name == '/text/redactor') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextRedactorScreen(),
      );
    }

    if (name == '/colors/color-temperature') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ColorTemperatureScreen(),
      );
    }

    if (name == '/dev/ini-json') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const IniJsonScreen(),
      );
    }

    if (name == '/audio/wav-dc-offset') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavDcOffsetScreen(),
      );
    }

    if (name == '/image/duotone') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageDuotoneScreen(),
      );
    }

    if (name == '/image/meme-generator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageMemeScreen(),
      );
    }

    if (name == '/audio/wav-waveform') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavWaveformScreen(),
      );
    }

    if (name == '/security/pbkdf2') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Pbkdf2Screen(),
      );
    }

    if (name == '/text/fake-data') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const FakeDataScreen(),
      );
    }

    if (name == '/datetime/work-hours') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WorkHoursScreen(),
      );
    }

    if (name == '/dev/json5') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Json5ConverterScreen(),
      );
    }

    if (name == '/text/csv-filter-sort') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CsvFilterSortScreen(),
      );
    }

    if (name == '/colors/color-difference') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ColorDifferenceScreen(),
      );
    }

    if (name == '/audio/wav-echo') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavEchoScreen(),
      );
    }

    if (name == '/image/vignette') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageVignetteScreen(),
      );
    }

    if (name == '/dev/crc32') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Crc32Screen(),
      );
    }

    if (name == '/text/csv-group') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CsvGroupAggregateScreen(),
      );
    }

    if (name == '/encoding/playfair') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PlayfairScreen(),
      );
    }

    if (name == '/audio/wav-speed') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavSpeedScreen(),
      );
    }

    if (name == '/image/posterize') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImagePosterizeScreen(),
      );
    }

    if (name == '/dev/json-flatten') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonFlattenScreen(),
      );
    }

    if (name == '/security/hotp') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HotpScreen(),
      );
    }

    if (name == '/datetime/moon-phase') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MoonPhaseScreen(),
      );
    }

    if (name == '/image/edge-detector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageEdgeDetectorScreen(),
      );
    }

    if (name == '/audio/wav-tremolo') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavTremoloScreen(),
      );
    }

    if (name == '/dev/json-merge') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonMergeScreen(),
      );
    }

    if (name == '/text/markdown-table-formatter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownTableFormatterScreen(),
      );
    }

    if (name == '/image/hue-shift') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageHueShiftScreen(),
      );
    }

    if (name == '/audio/wav-noise-gate') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavNoiseGateScreen(),
      );
    }

    if (name == '/converters/ppi') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PpiCalculatorScreen(),
      );
    }

    if (name == '/text/csv-transpose') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CsvTransposeScreen(),
      );
    }

    if (name == '/image/threshold') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageThresholdScreen(),
      );
    }

    if (name == '/audio/wav-compressor') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavCompressorScreen(),
      );
    }

    if (name == '/security/hmac') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HmacScreen(),
      );
    }

    if (name == '/dev/json-patch') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonPatchScreen(),
      );
    }

    if (name == '/image/effects') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageEffectsScreen(),
      );
    }

    if (name == '/image/favicon') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const FaviconGeneratorScreen(),
      );
    }

    if (name == '/datetime/sleep-cycle') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SleepCycleScreen(),
      );
    }

    if (name == '/converters/cooking') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CookingConverterScreen(),
      );
    }

    if (name == '/image/emboss') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageEmbossScreen(),
      );
    }

    if (name == '/audio/wav-noise') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavNoiseGeneratorScreen(),
      );
    }

    if (name == '/dev/line-endings') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const LineEndingConverterScreen(),
      );
    }

    if (name == '/converters/fuel-economy') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const FuelEconomyScreen(),
      );
    }

    if (name == '/encoding/bacon') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BaconCipherScreen(),
      );
    }

    if (name == '/image/dither') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageDitherScreen(),
      );
    }

    if (name == '/audio/wav-bitcrusher') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavBitcrusherScreen(),
      );
    }

    if (name == '/text/wrapper') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextWrapperScreen(),
      );
    }

    if (name == '/text/cleaner') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextCleanerScreen(),
      );
    }

    if (name == '/colors/apca') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ApcaContrastScreen(),
      );
    }

    if (name == '/datetime/julian-date') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JulianDateScreen(),
      );
    }

    if (name == '/image/noise') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageNoiseScreen(),
      );
    }

    if (name == '/audio/wav-ring-modulator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavRingModulatorScreen(),
      );
    }

    if (name == '/security/shamir') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ShamirSecretSharingScreen(),
      );
    }

    if (name == '/encoding/gray-code') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GrayCodeScreen(),
      );
    }

    if (name == '/image/bloom') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageBloomScreen(),
      );
    }

    if (name == '/audio/wav-distortion') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavDistortionScreen(),
      );
    }

    if (name == '/dev/query-string') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const QueryStringJsonScreen(),
      );
    }

    if (name == '/dev/shell-quote') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ShellQuoteScreen(),
      );
    }

    if (name == '/encoding/polybius') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PolybiusScreen(),
      );
    }

    if (name == '/image/chromatic-aberration') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageChromaticAberrationScreen(),
      );
    }

    if (name == '/audio/wav-chorus') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavChorusScreen(),
      );
    }

    if (name == '/converters/frequency') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const FrequencyScreen(),
      );
    }

    if (name == '/encoding/braille') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BrailleScreen(),
      );
    }

    if (name == '/image/oil-paint') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageOilPaintScreen(),
      );
    }

    if (name == '/audio/wav-stereo-widener') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavStereoWidenerScreen(),
      );
    }

    if (name == '/dev/meta-tags') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MetaTagsScreen(),
      );
    }

    if (name == '/text/csv-merge') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CsvMergerScreen(),
      );
    }

    if (name == '/dev/glob-tester') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GlobTesterScreen(),
      );
    }

    if (name == '/image/swirl') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageSwirlScreen(),
      );
    }

    if (name == '/audio/wav-limiter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavLimiterScreen(),
      );
    }

    if (name == '/converters/power') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PowerScreen(),
      );
    }

    if (name == '/security/random-bytes') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RandomBytesScreen(),
      );
    }

    if (name == '/dev/json-pointer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonPointerScreen(),
      );
    }

    if (name == '/encoding/a1z26') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const A1Z26Screen(),
      );
    }

    if (name == '/image/color-replacer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageColorReplacerScreen(),
      );
    }

    if (name == '/audio/wav-flanger') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavFlangerScreen(),
      );
    }

    if (name == '/converters/torque') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TorqueScreen(),
      );
    }

    if (name == '/dev/robots-txt') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RobotsGeneratorScreen(),
      );
    }

    if (name == '/datetime/meeting-planner') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MeetingPlannerScreen(),
      );
    }

    if (name == '/image/channel-mixer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageChannelMixerScreen(),
      );
    }

    if (name == '/audio/wav-filter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavFilterScreen(),
      );
    }

    if (name == '/text/csv-join') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CsvJoinScreen(),
      );
    }

    if (name == '/security/basic-auth') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BasicAuthScreen(),
      );
    }

    if (name == '/image/halftone') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageHalftoneScreen(),
      );
    }

    if (name == '/audio/wav-reverb') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavReverbScreen(),
      );
    }

    if (name == '/converters/data-rate') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DataRateScreen(),
      );
    }

    if (name == '/text/markdown-plain') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownPlainScreen(),
      );
    }

    if (name == '/developer/html-jsx') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HtmlJsxScreen(),
      );
    }

    if (name == '/text/subtitle-converter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SubtitleConverterScreen(),
      );
    }

    if (name == '/image/invert') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageInvertScreen(),
      );
    }

    if (name == '/audio/wav-vocal-remover') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavVocalRemoverScreen(),
      );
    }

    if (name == '/converters/data-size') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DataSizeScreen(),
      );
    }

    if (name == '/developer/box-shadow') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BoxShadowScreen(),
      );
    }

    if (name == '/text/summarizer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextSummarizerScreen(),
      );
    }

    if (name == '/image/color-balance') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageColorBalanceScreen(),
      );
    }

    if (name == '/audio/wav-phaser') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavPhaserScreen(),
      );
    }

    if (name == '/converters/speed') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SpeedScreen(),
      );
    }

    if (name == '/datetime/sunrise-sunset') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SunriseSunsetScreen(),
      );
    }

    if (name == '/colors/shades') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ColorShadesScreen(),
      );
    }

    if (name == '/security/csp') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CspHeaderScreen(),
      );
    }

    if (name == '/developer/conventional-commit') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ConventionalCommitScreen(),
      );
    }

    if (name == '/converters/pressure') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PressureScreen(),
      );
    }

    if (name == '/security/secret-scanner') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SecretScannerScreen(),
      );
    }

    if (name == '/text/markdown-links') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownLinksScreen(),
      );
    }

    if (name == '/audio/wav-vibrato') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavVibratoScreen(),
      );
    }

    if (name == '/encoding/crockford-base32') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CrockfordBase32Screen(),
      );
    }

    if (name == '/developer/editorconfig') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const EditorConfigScreen(),
      );
    }

    if (name == '/developer/htaccess-redirect') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HtaccessRedirectScreen(),
      );
    }

    if (name == '/image/channel-extractor') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageChannelExtractorScreen(),
      );
    }

    if (name == '/encoding/tap-code') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TapCodeScreen(),
      );
    }

    if (name == '/converters/energy') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const EnergyScreen(),
      );
    }

    if (name == '/audio/wav-auto-pan') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavAutoPanScreen(),
      );
    }

    if (name == '/developer/flexbox') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const FlexboxScreen(),
      );
    }

    if (name == '/image/histogram-equalizer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageHistogramEqualizerScreen(),
      );
    }

    if (name == '/audio/wav-eq') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavEqScreen(),
      );
    }

    if (name == '/security/url-safety') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UrlSafetyScreen(),
      );
    }

    if (name == '/datetime/zodiac') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ZodiacScreen(),
      );
    }

    if (name == '/developer/text-shadow') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextShadowScreen(),
      );
    }

    if (name == '/text/subtitle-shifter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SubtitleShifterScreen(),
      );
    }

    if (name == '/encoding/ieee754') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Ieee754Screen(),
      );
    }

    if (name == '/colors/oklch') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const OklchScreen(),
      );
    }

    if (name == '/converters/angle') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AngleScreen(),
      );
    }

    if (name == '/developer/ascii-table') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AsciiTableScreen(),
      );
    }

    if (name == '/image/color-tint') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageColorTintScreen(),
      );
    }

    if (name == '/security/password-policy') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PasswordPolicyScreen(),
      );
    }

    if (name == '/audio/wav-ping-pong-delay') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavPingPongDelayScreen(),
      );
    }

    if (name == '/converters/temperature') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TemperatureScreen(),
      );
    }

    if (name == '/developer/css-grid') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CssGridScreen(),
      );
    }

    if (name == '/text/reverser') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextReverserScreen(),
      );
    }

    if (name == '/image/curves') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageCurvesScreen(),
      );
    }

    if (name == '/audio/wav-phase-inverter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavPhaseInverterScreen(),
      );
    }

    if (name == '/converters/paper-size') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PaperSizeScreen(),
      );
    }

    if (name == '/developer/css-filter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CssFilterScreen(),
      );
    }

    if (name == '/security/sri') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SriHashScreen(),
      );
    }

    if (name == '/image/median-filter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageMedianFilterScreen(),
      );
    }

    if (name == '/audio/wav-stereo-balance') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavBalanceScreen(),
      );
    }

    if (name == '/converters/time') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TimeScreen(),
      );
    }

    if (name == '/developer/sitemap') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SitemapGeneratorScreen(),
      );
    }

    if (name == '/encode/base36') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Base36Screen(),
      );
    }

    if (name == '/image/gaussian-blur') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageGaussianBlurScreen(),
      );
    }

    if (name == '/audio/wav-sweep') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavSweepScreen(),
      );
    }

    if (name == '/security/recovery-codes') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RecoveryCodesScreen(),
      );
    }

    if (name == '/developer/css-keyframes') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CssKeyframesScreen(),
      );
    }

    if (name == '/text/smart-quotes') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SmartQuotesScreen(),
      );
    }

    if (name == '/image/solarize') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageSolarizeScreen(),
      );
    }

    if (name == '/audio/wav-reverse-reverb') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavReverseReverbScreen(),
      );
    }

    if (name == '/converters/flow-rate') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const FlowRateScreen(),
      );
    }

    if (name == '/security/headers') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SecurityHeadersScreen(),
      );
    }

    if (name == '/text/repeater') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextRepeaterScreen(),
      );
    }

    if (name == '/image/color-quantizer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageColorQuantizerScreen(),
      );
    }

    if (name == '/audio/wav-stereo-analyzer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavStereoAnalyzerScreen(),
      );
    }

    if (name == '/converters/density') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DensityScreen(),
      );
    }

    if (name == '/developer/docker-run') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DockerRunScreen(),
      );
    }

    if (name == '/datetime/countdown') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CountdownScreen(),
      );
    }

    if (name == '/security/cors') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CorsHeaderGeneratorScreen(),
      );
    }

    if (name == '/image/channel-swap') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageChannelSwapScreen(),
      );
    }

    if (name == '/text/random-picker') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RandomPickerScreen(),
      );
    }

    if (name == '/developer/nginx-config') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const NginxConfigScreen(),
      );
    }

    if (name == '/text/align') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextAlignScreen(),
      );
    }

    if (name == '/image/circle-crop') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageCircleCropScreen(),
      );
    }

    if (name == '/audio/wav-dither') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavDitherScreen(),
      );
    }

    if (name == '/datetime/calendar') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CalendarScreen(),
      );
    }

    if (name == '/developer/gitattributes') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GitattributesScreen(),
      );
    }

    if (name == '/text/line-number') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextLineNumbererScreen(),
      );
    }

    if (name == '/image/reflection') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageReflectionScreen(),
      );
    }

    if (name == '/audio/wav-spectrum') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavSpectrumAnalyzerScreen(),
      );
    }

    if (name == '/converters/iso-duration') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const IsoDurationScreen(),
      );
    }

    if (name == '/developer/systemd-service') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SystemdServiceScreen(),
      );
    }

    if (name == '/text/unicode-styler') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UnicodeTextStylerScreen(),
      );
    }

    if (name == '/image/drop-shadow') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageDropShadowScreen(),
      );
    }

    if (name == '/audio/wav-silence-insert') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavSilenceInserterScreen(),
      );
    }

    if (name == '/security/openssl-command') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const OpensslCommandScreen(),
      );
    }

    if (name == '/developer/ssh-config') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SshConfigScreen(),
      );
    }

    if (name == '/text/truncate') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextTruncatorScreen(),
      );
    }

    if (name == '/image/color-splash') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageColorSplashScreen(),
      );
    }

    if (name == '/audio/wav-envelope') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavEnvelopeShaperScreen(),
      );
    }

    if (name == '/datetime/recurring-dates') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RecurringDateScreen(),
      );
    }

    if (name == '/developer/dockerignore') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DockerignoreScreen(),
      );
    }

    if (name == '/text/extract-numbers') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const NumberExtractorScreen(),
      );
    }

    if (name == '/image/motion-blur') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageMotionBlurScreen(),
      );
    }

    if (name == '/audio/wav-dynamics') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavDynamicsAnalyzerScreen(),
      );
    }

    if (name == '/security/security-txt') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SecurityTxtScreen(),
      );
    }

    if (name == '/developer/dockerfile') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DockerfileScreen(),
      );
    }

    if (name == '/text/similarity') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextSimilarityScreen(),
      );
    }

    if (name == '/image/chroma-key') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageChromaKeyScreen(),
      );
    }

    if (name == '/audio/wav-silence-find') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavSilenceFinderScreen(),
      );
    }

    if (name == '/developer/badge') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GithubBadgeScreen(),
      );
    }

    if (name == '/developer/docker-compose') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DockerComposeScreen(),
      );
    }

    if (name == '/text/char-frequency') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CharacterFrequencyScreen(),
      );
    }

    if (name == '/image/spotlight-blur') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageSpotlightBlurScreen(),
      );
    }

    if (name == '/audio/wav-crossfade') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavCrossfaderScreen(),
      );
    }

    if (name == '/datetime/timecode') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TimecodeScreen(),
      );
    }

    if (name == '/developer/makefile') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MakefileScreen(),
      );
    }

    if (name == '/text/whitespace') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WhitespaceVisualizerScreen(),
      );
    }

    if (name == '/image/aspect-pad') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageAspectPadScreen(),
      );
    }

    if (name == '/audio/wav-pitch-shift') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavPitchShifterScreen(),
      );
    }

    if (name == '/encode/xor') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const XorCipherScreen(),
      );
    }

    if (name == '/developer/git-config') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GitConfigScreen(),
      );
    }

    if (name == '/text/markdown-escape') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownEscaperScreen(),
      );
    }

    if (name == '/image/pixel-sort') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImagePixelSortScreen(),
      );
    }

    if (name == '/audio/wav-time-stretch') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavTimeStretcherScreen(),
      );
    }

    if (name == '/converters/fraction') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const FractionConverterScreen(),
      );
    }

    if (name == '/developer/db-connection-uri') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DatabaseConnectionUriScreen(),
      );
    }

    if (name == '/text/line-range') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const LineRangeExtractorScreen(),
      );
    }

    if (name == '/image/tilt-shift') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageTiltShiftScreen(),
      );
    }

    if (name == '/audio/wav-spectrogram') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavSpectrogramScreen(),
      );
    }

    if (name == '/converters/percentage') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PercentageCalculatorScreen(),
      );
    }

    if (name == '/developer/git-hook') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GitHookScreen(),
      );
    }

    if (name == '/text/filename-sanitizer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const FilenameSanitizerScreen(),
      );
    }

    if (name == '/image/pencil-sketch') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImagePencilSketchScreen(),
      );
    }

    if (name == '/audio/wav-tempo') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavTempoDetectorScreen(),
      );
    }

    if (name == '/developer/comment-stripper') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CommentStripperScreen(),
      );
    }

    if (name == '/developer/systemd-timer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SystemdTimerScreen(),
      );
    }

    if (name == '/text/unified-diff') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UnifiedDiffScreen(),
      );
    }

    if (name == '/image/crt-effect') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageCrtEffectScreen(),
      );
    }

    if (name == '/audio/wav-key') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavKeyDetectorScreen(),
      );
    }

    if (name == '/colors/palette-contrast') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PaletteContrastScreen(),
      );
    }

    if (name == '/developer/kubernetes') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const KubernetesManifestScreen(),
      );
    }

    if (name == '/text/template') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TemplateRendererScreen(),
      );
    }

    if (name == '/image/comic-filter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageComicFilterScreen(),
      );
    }

    if (name == '/encoding/uuencode') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UuencodeScreen(),
      );
    }

    if (name == '/developer/license') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const LicenseGeneratorScreen(),
      );
    }

    if (name == '/developer/commit-validator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CommitValidatorScreen(),
      );
    }

    if (name == '/text/line-length') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const LineLengthScreen(),
      );
    }

    if (name == '/image/pixel-art') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImagePixelArtScreen(),
      );
    }

    if (name == '/security/json-redactor') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonRedactorScreen(),
      );
    }

    if (name == '/audio/wav-metronome') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavMetronomeScreen(),
      );
    }

    if (name == '/developer/sql-select') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SqlSelectScreen(),
      );
    }

    if (name == '/text/sentence-splitter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SentenceSplitterScreen(),
      );
    }

    if (name == '/audio/wav-declick') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavClickRemoverScreen(),
      );
    }

    if (name == '/converters/number-format') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const NumberFormatterScreen(),
      );
    }

    if (name == '/encoding/affine-cipher') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AffineCipherScreen(),
      );
    }

    if (name == '/developer/changelog-generator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ChangelogGeneratorScreen(),
      );
    }

    if (name == '/text/duplicate-words') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DuplicateWordFinderScreen(),
      );
    }

    if (name == '/image/kaleidoscope') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageKaleidoscopeScreen(),
      );
    }

    if (name == '/converters/words-to-number') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WordsToNumberScreen(),
      );
    }

    if (name == '/encoding/baudot') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BaudotScreen(),
      );
    }

    if (name == '/encoding/bifid') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BifidScreen(),
      );
    }

    if (name == '/image/fisheye') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageFisheyeScreen(),
      );
    }

    if (name == '/text/leet-speak') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const LeetSpeakScreen(),
      );
    }

    if (name == '/developer/package-json') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PackageJsonGeneratorScreen(),
      );
    }

    if (name == '/audio/wav-deesser') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavDeEsserScreen(),
      );
    }

    if (name == '/converters/excel-column') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ExcelColumnScreen(),
      );
    }

    if (name == '/developer/tsconfig') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TsconfigGeneratorScreen(),
      );
    }

    if (name == '/image/wave-distortion') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageWaveDistortionScreen(),
      );
    }

    if (name == '/text/zalgo') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ZalgoTextScreen(),
      );
    }

    if (name == '/audio/wav-notch') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavNotchFilterScreen(),
      );
    }

    if (name == '/image/glitch') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageGlitchScreen(),
      );
    }

    if (name == '/developer/mermaid-flowchart') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MermaidFlowchartScreen(),
      );
    }

    if (name == '/text/anagram-finder') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AnagramFinderScreen(),
      );
    }

    if (name == '/colors/css-extractor') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CssColorExtractorScreen(),
      );
    }

    if (name == '/audio/wav-stutter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavStutterScreen(),
      );
    }

    if (name == '/datetime/ics-event') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const IcsEventScreen(),
      );
    }

    if (name == '/developer/kubernetes-secret') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const KubernetesSecretScreen(),
      );
    }

    if (name == '/text/shuffle') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextShuffleScreen(),
      );
    }

    if (name == '/audio/morse-audio') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MorseAudioScreen(),
      );
    }

    if (name == '/image/grid-overlay') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageGridOverlayScreen(),
      );
    }

    if (name == '/encoding/enigma') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const EnigmaScreen(),
      );
    }

    if (name == '/converters/iban') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const IbanScreen(),
      );
    }

    if (name == '/text/vcard') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const VCardGeneratorScreen(),
      );
    }

    if (name == '/developer/sql-create-table') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SqlCreateTableScreen(),
      );
    }

    if (name == '/security/otp-auth-uri') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const OtpAuthUriScreen(),
      );
    }

    if (name == '/security/card-validator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CardValidatorScreen(),
      );
    }

    if (name == '/developer/json-to-go') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonToGoScreen(),
      );
    }

    if (name == '/developer/csv-to-xml') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CsvToXmlScreen(),
      );
    }

    if (name == '/colors/color-blind-palette') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ColorBlindPaletteScreen(),
      );
    }

    if (name == '/datetime/ics-parser') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const IcsParserScreen(),
      );
    }

    if (name == '/audio/mp3-cue-splitter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Mp3CueSplitterScreen(),
      );
    }

    if (name == '/converters/roman-calculator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RomanCalculatorScreen(),
      );
    }

    if (name == '/image/tiler') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageTilerScreen(),
      );
    }

    if (name == '/developer/openapi-endpoints') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const OpenApiEndpointsScreen(),
      );
    }

    if (name == '/text/html-table-json') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HtmlTableJsonScreen(),
      );
    }

    if (name == '/encoding/adfgx') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AdfgxScreen(),
      );
    }

    if (name == '/developer/dockerfile-linter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DockerfileLinterScreen(),
      );
    }

    if (name == '/security/zero-width') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ZeroWidthStegoScreen(),
      );
    }

    if (name == '/datetime/biorhythm') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BiorhythmScreen(),
      );
    }

    if (name == '/converters/chinese-numerals') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ChineseNumeralConverterScreen(),
      );
    }

    if (name == '/encoding/trifid') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TrifidCipherScreen(),
      );
    }

    if (name == '/datetime/hijri') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HijriDateConverterScreen(),
      );
    }

    if (name == '/converters/decibel') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DecibelConverterScreen(),
      );
    }

    if (name == '/developer/mac-address') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MacAddressToolkitScreen(),
      );
    }

    if (name == '/text/subtitle-merger') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SubtitleMergerScreen(),
      );
    }

    if (name == '/encoding/hamming') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HammingCodecScreen(),
      );
    }

    if (name == '/security/data-entropy') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DataEntropyAnalyzerScreen(),
      );
    }

    if (name == '/datetime/maya') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MayaCalendarScreen(),
      );
    }

    if (name == '/converters/tire-size') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TireSizeCalculatorScreen(),
      );
    }

    if (name == '/text/banner') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TextBannerScreen(),
      );
    }

    if (name == '/developer/shell-linter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ShellScriptLinterScreen(),
      );
    }

    if (name == '/text/diff-apply') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UnifiedDiffApplierScreen(),
      );
    }

    if (name == '/security/xor-cracker') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SingleByteXorCrackerScreen(),
      );
    }

    if (name == '/converters/awg-wire') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AwgWireGaugeScreen(),
      );
    }

    if (name == '/datetime/japanese-era') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JapaneseEraConverterScreen(),
      );
    }

    if (name == '/security/magic-bytes') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MagicBytesIdentifierScreen(),
      );
    }

    if (name == '/encoding/nihilist') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const NihilistCipherScreen(),
      );
    }

    if (name == '/converters/screen-size') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ScreenSizeCalculatorScreen(),
      );
    }

    if (name == '/text/csv-validator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CsvValidatorScreen(),
      );
    }

    if (name == '/developer/json-to-rust') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonToRustStructScreen(),
      );
    }

    if (name == '/security/hash-identifier') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HashIdentifierScreen(),
      );
    }

    if (name == '/encoding/base58check') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Base58CheckScreen(),
      );
    }

    if (name == '/text/html-to-plain') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HtmlToPlainTextScreen(),
      );
    }

    if (name == '/converters/shoe-size') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ShoeSizeConverterScreen(),
      );
    }

    if (name == '/developer/json-to-python') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonToPythonScreen(),
      );
    }

    if (name == '/encoding/utf16') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Utf16Utf32Screen(),
      );
    }

    if (name == '/security/email-header') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const EmailHeaderAnalyzerScreen(),
      );
    }

    if (name == '/developer/openapi-markdown') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const OpenApiMarkdownScreen(),
      );
    }

    if (name == '/text/markdown-latex') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownLatexScreen(),
      );
    }

    if (name == '/datetime/date-range-overlap') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DateRangeOverlapScreen(),
      );
    }

    if (name == '/encoding/bech32') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Bech32Screen(),
      );
    }

    if (name == '/developer/json-to-kotlin') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonToKotlinScreen(),
      );
    }

    if (name == '/text/csv-markdown') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CsvMarkdownScreen(),
      );
    }

    if (name == '/converters/bitcoin') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BitcoinUnitConverterScreen(),
      );
    }

    if (name == '/security/spf-dmarc') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SpfDmarcValidatorScreen(),
      );
    }

    if (name == '/datetime/hebrew-date') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HebrewDateConverterScreen(),
      );
    }

    if (name == '/encoding/bencode') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BencodeScreen(),
      );
    }

    if (name == '/developer/openapi-curl') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const OpenApiCurlScreen(),
      );
    }

    if (name == '/text/markdown-bbcode') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownBbcodeScreen(),
      );
    }

    if (name == '/security/image-lsb') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageLsbScreen(),
      );
    }

    if (name == '/text/subtitle-splitter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SubtitleSplitterScreen(),
      );
    }

    if (name == '/developer/json-to-csharp') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonToCSharpScreen(),
      );
    }

    if (name == '/security/pem-der') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PemDerConverterScreen(),
      );
    }

    if (name == '/encoding/intel-hex') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const IntelHexScreen(),
      );
    }

    if (name == '/datetime/sidereal-time') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SiderealTimeScreen(),
      );
    }

    if (name == '/text/csv-to-yaml') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CsvYamlScreen(),
      );
    }

    if (name == '/encoding/srecord') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SRecordScreen(),
      );
    }

    if (name == '/security/tls-cipher') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TlsCipherScreen(),
      );
    }

    if (name == '/converters/ring-size') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RingSizeConverterScreen(),
      );
    }

    if (name == '/datetime/easter-date') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const EasterDateScreen(),
      );
    }

    if (name == '/developer/json-to-java') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonToJavaScreen(),
      );
    }

    if (name == '/security/pgp-armor') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PgpArmorScreen(),
      );
    }

    if (name == '/encoding/vlq') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const VlqCodecScreen(),
      );
    }

    if (name == '/datetime/jalali-date') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JalaliDateConverterScreen(),
      );
    }

    if (name == '/converters/oven-temperature') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const OvenTemperatureScreen(),
      );
    }

    if (name == '/developer/json-to-sql-insert') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonToSqlInsertScreen(),
      );
    }

    if (name == '/text/markdown-to-asciidoc') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownAsciidocScreen(),
      );
    }

    if (name == '/encoding/cbor') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CborCodecScreen(),
      );
    }

    if (name == '/datetime/ethiopian-date') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const EthiopianDateConverterScreen(),
      );
    }

    if (name == '/security/file-type-verifier') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const FileTypeVerifierScreen(),
      );
    }

    if (name == '/developer/openapi-to-typescript') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const OpenApiTypescriptScreen(),
      );
    }

    if (name == '/security/confusable-detector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ConfusableDetectorScreen(),
      );
    }

    if (name == '/encoding/crc8-crc16') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CrcCalculatorScreen(),
      );
    }

    if (name == '/datetime/pregnancy-due-date') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PregnancyDueDateScreen(),
      );
    }

    if (name == '/converters/video-bitrate') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const VideoBitrateCalculatorScreen(),
      );
    }

    if (name == '/text/yaml-to-csv') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const YamlCsvScreen(),
      );
    }

    if (name == '/audio/dtmf-generator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DtmfGeneratorScreen(),
      );
    }

    if (name == '/datetime/discord-timestamp') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DiscordTimestampScreen(),
      );
    }

    if (name == '/developer/regex-explainer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RegexExplainerScreen(),
      );
    }

    if (name == '/security/wpa-psk') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WpaPskScreen(),
      );
    }

    if (name == '/text/yaml-toml') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const YamlTomlScreen(),
      );
    }

    if (name == '/developer/json-schema-to-typescript') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonSchemaToTypescriptScreen(),
      );
    }

    if (name == '/encoding/rc4') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Rc4CipherScreen(),
      );
    }

    if (name == '/audio/midi-note') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MidiNoteConverterScreen(),
      );
    }

    if (name == '/developer/uuid-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UuidInspectorScreen(),
      );
    }

    if (name == '/developer/cidr-merge') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CidrMergeScreen(),
      );
    }

    if (name == '/security/jwk-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JwkInspectorScreen(),
      );
    }

    if (name == '/audio/tempo-delay') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TempoDelayCalculatorScreen(),
      );
    }

    if (name == '/text/mojibake-fixer') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MojibakeFixerScreen(),
      );
    }

    if (name == '/converters/rf-wavelength') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RfWavelengthCalculatorScreen(),
      );
    }

    if (name == '/text/git-conflict-resolver') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GitConflictResolverScreen(),
      );
    }

    if (name == '/encoding/xxtea') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const XxteaCipherScreen(),
      );
    }

    if (name == '/developer/protobuf-wire-decoder') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ProtobufWireDecoderScreen(),
      );
    }

    if (name == '/colors/gpl-palette') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GplPaletteConverterScreen(),
      );
    }

    if (name == '/audio/room-modes') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RoomModeCalculatorScreen(),
      );
    }

    if (name == '/developer/json-to-zod') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonToZodScreen(),
      );
    }

    if (name == '/text/markdown-rst') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownRstScreen(),
      );
    }

    if (name == '/encoding/fnv-murmur') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const FnvMurmurHashScreen(),
      );
    }

    if (name == '/converters/gear-speed') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GearSpeedCalculatorScreen(),
      );
    }

    if (name == '/datetime/coptic-date') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CopticDateConverterScreen(),
      );
    }

    if (name == '/encoding/hill-cipher') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HillCipherScreen(),
      );
    }

    if (name == '/text/csv-delimiter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CsvDelimiterConverterScreen(),
      );
    }

    if (name == '/security/dkim-validator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DkimValidatorScreen(),
      );
    }

    if (name == '/colors/wavelength-color') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WavelengthColorConverterScreen(),
      );
    }

    if (name == '/developer/graphql-typescript') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GraphqlTypescriptScreen(),
      );
    }

    if (name == '/text/markdown-org') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownOrgScreen(),
      );
    }

    if (name == '/developer/json-schema-to-zod') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonSchemaZodScreen(),
      );
    }

    if (name == '/security/mta-sts-validator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MtaStsValidatorScreen(),
      );
    }

    if (name == '/colors/cielab') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CielabColorConverterScreen(),
      );
    }

    if (name == '/audio/midi-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MidiFileInspectorScreen(),
      );
    }

    if (name == '/security/scrypt') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ScryptScreen(),
      );
    }

    if (name == '/dev/properties-json') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PropertiesJsonScreen(),
      );
    }

    if (name == '/developer/css-clamp') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CssClampScreen(),
      );
    }

    if (name == '/image/trim') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageTrimScreen(),
      );
    }

    if (name == '/encoding/scytale') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ScytaleCipherScreen(),
      );
    }

    if (name == '/developer/json-to-swift') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonToSwiftScreen(),
      );
    }

    if (name == '/text/markdown-mediawiki') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownMediaWikiScreen(),
      );
    }

    if (name == '/security/caa-validator') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CaaValidatorScreen(),
      );
    }

    if (name == '/datetime/us-federal-holidays') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const UsFederalHolidaysScreen(),
      );
    }

    if (name == '/encoding/autokey') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AutokeyCipherScreen(),
      );
    }

    if (name == '/security/hkdf') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HkdfScreen(),
      );
    }

    if (name == '/audio/dtmf-decoder') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DtmfDecoderScreen(),
      );
    }

    if (name == '/text/subtitle-plain') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SubtitlePlainScreen(),
      );
    }

    if (name == '/developer/json-to-php') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonToPhpScreen(),
      );
    }

    if (name == '/image/flatten') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageFlattenScreen(),
      );
    }

    if (name == '/text/markdown-typst') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownTypstScreen(),
      );
    }

    if (name == '/encoding/messagepack') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MessagePackScreen(),
      );
    }

    if (name == '/security/sha3') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Sha3Screen(),
      );
    }

    if (name == '/developer/json-to-graphql') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonToGraphqlScreen(),
      );
    }

    if (name == '/image/convolution') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageConvolutionScreen(),
      );
    }

    if (name == '/developer/json-to-cpp') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonToCppScreen(),
      );
    }

    if (name == '/text/org-markdown') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const OrgMarkdownScreen(),
      );
    }

    if (name == '/security/blake2b') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Blake2Screen(),
      );
    }

    if (name == '/datetime/developer-timestamp') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DeveloperTimestampScreen(),
      );
    }

    if (name == '/image/overlay') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ImageOverlayScreen(),
      );
    }

    if (name == '/developer/json-to-ruby') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JsonToRubyScreen(),
      );
    }

    if (name == '/text/asciidoc-markdown') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AsciiDocMarkdownScreen(),
      );
    }

    if (name == '/encoding/chacha20') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ChaCha20Screen(),
      );
    }

    if (name == '/audio/midi-csv') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MidiCsvScreen(),
      );
    }

    if (name == '/converters/gps-coordinates') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GpsCoordinatesScreen(),
      );
    }

    if (name == '/security/poly1305') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Poly1305Screen(),
      );
    }

    if (name == '/text/rst-markdown') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RstMarkdownScreen(),
      );
    }

    if (name == '/audio/midi-wav') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MidiWavScreen(),
      );
    }

    if (name == '/converters/radiation-units') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RadiationConverterScreen(),
      );
    }

    if (name == '/encoding/gzip') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GzipScreen(),
      );
    }

    if (name == '/security/chacha20-poly1305') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ChaCha20Poly1305Screen(),
      );
    }

    if (name == '/text/markdown-jira') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MarkdownJiraScreen(),
      );
    }

    if (name == '/audio/csv-midi') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CsvMidiScreen(),
      );
    }

    if (name == '/converters/weather-comfort') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WeatherComfortScreen(),
      );
    }

    if (name == '/image/wifi-qr') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WifiQrScreen(),
      );
    }

    if (name == '/converters/dew-point') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DewPointScreen(),
      );
    }

    if (name == '/developer/snowflake-id') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SnowflakeIdScreen(),
      );
    }

    if (name == '/audio/midi-transpose') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MidiTransposeScreen(),
      );
    }

    if (name == '/developer/toml-formatter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TomlFormatterScreen(),
      );
    }

    if (name == '/text/bbcode-markdown') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BbcodeMarkdownScreen(),
      );
    }

    if (name == '/security/blake3') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Blake3Screen(),
      );
    }

    if (name == '/converters/resistor-color') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ResistorColorScreen(),
      );
    }

    if (name == '/converters/gpx-track') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GpxTrackScreen(),
      );
    }

    if (name == '/encoding/crc-wide') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CrcWideScreen(),
      );
    }

    if (name == '/text/latex-markdown') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const LatexMarkdownScreen(),
      );
    }

    if (name == '/security/ed25519') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Ed25519Screen(),
      );
    }

    if (name == '/security/argon2id') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Argon2idScreen(),
      );
    }

    if (name == '/encoding/lz4') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Lz4Screen(),
      );
    }

    if (name == '/audio/aiff-wav') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AiffWavScreen(),
      );
    }

    if (name == '/image/png-chunks') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PngChunksScreen(),
      );
    }

    if (name == '/security/aes-gcm') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AesGcmScreen(),
      );
    }

    if (name == '/audio/flac-metadata') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const FlacMetadataScreen(),
      );
    }

    if (name == '/text/xml-yaml') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const XmlYamlScreen(),
      );
    }

    if (name == '/encoding/asn1-der') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Asn1DerScreen(),
      );
    }

    if (name == '/image/gif-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const GifInspectorScreen(),
      );
    }

    if (name == '/security/bcrypt') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BcryptHasherScreen(),
      );
    }

    if (name == '/text/rss-atom') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const RssAtomScreen(),
      );
    }

    if (name == '/encoding/lzw') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const LzwScreen(),
      );
    }

    if (name == '/audio/mp4-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Mp4InspectorScreen(),
      );
    }

    if (name == '/audio/lrc-lyrics') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const LrcLyricsScreen(),
      );
    }

    if (name == '/encoding/huffman') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const HuffmanScreen(),
      );
    }

    if (name == '/text/ass-srt') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AssSrtScreen(),
      );
    }

    if (name == '/image/webp-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WebpInspectorScreen(),
      );
    }

    if (name == '/audio/adts-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AdtsInspectorScreen(),
      );
    }

    if (name == '/developer/tar-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TarInspectorScreen(),
      );
    }

    if (name == '/security/x25519') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const X25519Screen(),
      );
    }

    if (name == '/audio/ogg-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const OggInspectorScreen(),
      );
    }

    if (name == '/image/tiff-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TiffInspectorScreen(),
      );
    }

    if (name == '/developer/zip-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ZipInspectorScreen(),
      );
    }

    if (name == '/text/front-matter') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const FrontMatterScreen(),
      );
    }

    if (name == '/developer/elf-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const ElfInspectorScreen(),
      );
    }

    if (name == '/developer/pe-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PeInspectorScreen(),
      );
    }

    if (name == '/developer/java-class-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JavaClassInspectorScreen(),
      );
    }

    if (name == '/developer/sqlite-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SqliteInspectorScreen(),
      );
    }

    if (name == '/image/ico-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const IcoInspectorScreen(),
      );
    }

    if (name == '/developer/macho-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MachOInspectorScreen(),
      );
    }

    if (name == '/developer/wasm-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const WasmInspectorScreen(),
      );
    }

    if (name == '/image/bmp-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BmpInspectorScreen(),
      );
    }

    if (name == '/text/mime-email') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MimeEmailParserScreen(),
      );
    }

    if (name == '/security/sm4') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Sm4CipherScreen(),
      );
    }

    if (name == '/developer/dex-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const DexInspectorScreen(),
      );
    }

    if (name == '/image/jpeg-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const JpegInspectorScreen(),
      );
    }

    if (name == '/security/sm3') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const Sm3HashScreen(),
      );
    }

    if (name == '/encoding/bson') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BsonCodecScreen(),
      );
    }

    if (name == '/image/psd-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PsdInspectorScreen(),
      );
    }

    if (name == '/developer/axml-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const AxmlInspectorScreen(),
      );
    }

    if (name == '/developer/cfb-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const CfbInspectorScreen(),
      );
    }

    if (name == '/text/mbox-mailbox') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const MboxMailboxScreen(),
      );
    }

    if (name == '/security/fernet') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const FernetScreen(),
      );
    }

    if (name == '/image/icns-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const IcnsInspectorScreen(),
      );
    }

    if (name == '/developer/bplist-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const BplistInspectorScreen(),
      );
    }

    if (name == '/developer/pcap-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PcapInspectorScreen(),
      );
    }

    if (name == '/encoding/nbt-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const NbtInspectorScreen(),
      );
    }

    if (name == '/image/qoi-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const QoiInspectorScreen(),
      );
    }

    if (name == '/image/tga-inspector') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const TgaInspectorScreen(),
      );
    }

    final entry = ToolRegistry.byRoute(name);
    if (entry != null) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => ToolPlaceholderScreen(entry: entry),
      );
    }

    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Not found')),
        body: const Center(
          child: Text(
            'Unknown route. Use the command palette or home dashboard.',
          ),
        ),
      ),
    );
  }
}
