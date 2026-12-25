import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dexor/app.dart';
import 'package:dexor/core/registry/tool_registry.dart';
import 'package:dexor/features/pdf_tools/pdf_toolkit_models.dart';
import 'package:dexor/features/pdf_tools/pdf_toolkit_screen.dart';
import 'package:dexor/features/developer_tools/csv_json/csv_json_screen.dart';
import 'package:dexor/features/developer_tools/json_to_models/json_to_models_screen.dart';
import 'package:dexor/features/text_data/line_sorter/line_sorter_screen.dart';
import 'package:dexor/features/image/image_effects/image_effects_screen.dart';
import 'package:dexor/features/image/favicon_generator/favicon_generator_screen.dart';
import 'package:dexor/features/developer_tools/xml_formatter/xml_formatter_screen.dart';
import 'package:dexor/features/encoding_tools/number_base/number_base_converter_screen.dart';
import 'package:dexor/features/image/image_collage/image_collage_screen.dart';
import 'package:dexor/features/image/image_blur/image_blur_screen.dart';
import 'package:dexor/features/security/file_checksum/file_checksum_screen.dart';
import 'package:dexor/features/text_data/markdown_html/markdown_html_screen.dart';
import 'package:dexor/features/developer_tools/sql_formatter/sql_formatter_screen.dart';
import 'package:dexor/features/image/color_vision/color_vision_screen.dart';
import 'package:dexor/features/encoding_tools/base32/base32_screen.dart';
import 'package:dexor/features/text_data/text_replace/text_replace_screen.dart';
import 'package:dexor/features/developer_tools/xml_json/xml_json_screen.dart';
import 'package:dexor/features/image/image_watermark/image_watermark_screen.dart';
import 'package:dexor/features/security/totp/totp_screen.dart';
import 'package:dexor/features/developer_tools/toml_json/toml_json_screen.dart';
import 'package:dexor/features/developer_tools/css_formatter/css_formatter_screen.dart';
import 'package:dexor/features/image/image_compare/image_compare_screen.dart';
import 'package:dexor/features/image/barcode_generator/barcode_generator_screen.dart';
import 'package:dexor/features/encoding_tools/cipher/cipher_screen.dart';
import 'package:dexor/features/text_data/data_extractor/data_extractor_screen.dart';
import 'package:dexor/features/image/image_frame/image_frame_screen.dart';
import 'package:dexor/features/developer_tools/html_formatter/html_formatter_screen.dart';
import 'package:dexor/features/developer_tools/jsonpath/jsonpath_screen.dart';
import 'package:dexor/features/developer_tools/json_schema/json_schema_screen.dart';
import 'package:dexor/features/encoding_tools/base58/base58_screen.dart';
import 'package:dexor/features/text_data/markdown_table/markdown_table_screen.dart';
import 'package:dexor/features/image/image_ascii/image_ascii_screen.dart';
import 'package:dexor/features/datetime/date_calculator/date_calculator_screen.dart';
import 'package:dexor/features/developer_tools/json_diff/json_diff_screen.dart';
import 'package:dexor/features/developer_tools/jwt_builder/jwt_builder_screen.dart';
import 'package:dexor/features/image/image_placeholder/image_placeholder_screen.dart';
import 'package:dexor/features/text_data/markdown_toc/markdown_toc_screen.dart';
import 'package:dexor/features/text_data/word_frequency/word_frequency_screen.dart';
import 'package:dexor/features/developer_tools/url_codec/url_codec_screen.dart';
import 'package:dexor/features/developer_tools/subnet_calculator/subnet_calculator_screen.dart';
import 'package:dexor/features/text_data/html_to_markdown/html_to_markdown_screen.dart';
import 'package:dexor/features/image/image_palette/image_palette_screen.dart';
import 'package:dexor/features/developer_tools/json_lines/json_lines_screen.dart';
import 'package:dexor/features/developer_tools/string_escaper/string_escaper_screen.dart';
import 'package:dexor/features/image/image_stitcher/image_stitcher_screen.dart';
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
import 'package:dexor/features/image/image_levels/image_levels_screen.dart';
import 'package:dexor/features/text_data/markdown_table_csv/markdown_table_csv_screen.dart';
import 'package:dexor/features/encoding_tools/data_uri/data_uri_screen.dart';
import 'package:dexor/features/developer_tools/semver/semver_screen.dart';
import 'package:dexor/features/developer_tools/curl_converter/curl_converter_screen.dart';
import 'package:dexor/features/image/sharpen/image_sharpen_screen.dart';
import 'package:dexor/features/datetime/week_number/week_number_screen.dart';
import 'package:dexor/features/encoding_tools/vigenere/vigenere_screen.dart';
import 'package:dexor/features/encoding_tools/base85/base85_screen.dart';
import 'package:dexor/features/developer_tools/http_status/http_status_screen.dart';
import 'package:dexor/features/datetime/cron_builder/cron_builder_screen.dart';
import 'package:dexor/features/image/image_histogram/image_histogram_screen.dart';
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
import 'package:dexor/features/text_data/bionic_reading/bionic_reading_screen.dart';
import 'package:dexor/features/image/base64_to_image/base64_to_image_screen.dart';
import 'package:dexor/features/developer_tools/gitignore_generator/gitignore_generator_screen.dart';
import 'package:dexor/features/converters/aspect_ratio/aspect_ratio_screen.dart';
import 'package:dexor/features/colors/color_mixer/color_mixer_screen.dart';
import 'package:dexor/features/audio/wav_tone_generator/wav_tone_generator_screen.dart';
import 'package:dexor/features/datetime/sleep_cycle/sleep_cycle_screen.dart';
import 'package:dexor/features/converters/cooking_converter/cooking_converter_screen.dart';
import 'package:dexor/features/image/image_emboss/image_emboss_screen.dart';
import 'package:dexor/features/audio/wav_noise_generator/wav_noise_generator_screen.dart';
import 'package:dexor/features/developer_tools/line_endings/line_endings_screen.dart';
import 'package:dexor/features/converters/fuel_economy/fuel_economy_screen.dart';
import 'package:dexor/features/encoding_tools/bacon_cipher/bacon_cipher_screen.dart';
import 'package:dexor/features/image/image_dither/image_dither_screen.dart';
import 'package:dexor/features/audio/wav_bitcrusher/wav_bitcrusher_screen.dart';
import 'package:dexor/features/text_data/text_wrapper/text_wrapper_screen.dart';
import 'package:dexor/features/text_data/text_cleaner/text_cleaner_screen.dart';
import 'package:dexor/features/colors/apca_contrast/apca_contrast_screen.dart';
import 'package:dexor/features/datetime/julian_date/julian_date_screen.dart';
import 'package:dexor/features/image/image_noise/image_noise_screen.dart';
import 'package:dexor/features/audio/wav_ring_modulator/wav_ring_modulator_screen.dart';
import 'package:dexor/features/security/shamir_secret_sharing/shamir_secret_sharing_screen.dart';
import 'package:dexor/features/encoding_tools/gray_code/gray_code_screen.dart';
import 'package:dexor/features/image/image_bloom/image_bloom_screen.dart';
import 'package:dexor/features/audio/wav_distortion/wav_distortion_screen.dart';
import 'package:dexor/features/developer_tools/query_string_json/query_string_json_screen.dart';
import 'package:dexor/features/developer_tools/shell_quote/shell_quote_screen.dart';
import 'package:dexor/features/encoding_tools/polybius/polybius_screen.dart';
import 'package:dexor/features/image/image_chromatic_aberration/image_chromatic_aberration_screen.dart';
import 'package:dexor/features/audio/wav_chorus/wav_chorus_screen.dart';
import 'package:dexor/features/converters/frequency/frequency_screen.dart';
import 'package:dexor/features/encoding_tools/braille/braille_screen.dart';
import 'package:dexor/features/image/image_oil_paint/image_oil_paint_screen.dart';
import 'package:dexor/features/audio/wav_stereo_widener/wav_stereo_widener_screen.dart';
import 'package:dexor/features/developer_tools/meta_tags/meta_tags_screen.dart';
import 'package:dexor/features/text_data/csv_merger/csv_merger_screen.dart';
import 'package:dexor/features/developer_tools/glob_tester/glob_tester_screen.dart';
import 'package:dexor/features/image/image_swirl/image_swirl_screen.dart';
import 'package:dexor/features/audio/wav_limiter/wav_limiter_screen.dart';
import 'package:dexor/features/converters/power/power_screen.dart';
import 'package:dexor/features/security/random_bytes/random_bytes_screen.dart';
import 'package:dexor/features/developer_tools/json_pointer/json_pointer_screen.dart';
import 'package:dexor/features/encoding_tools/a1z26/a1z26_screen.dart';
import 'package:dexor/features/image/image_color_replacer/image_color_replacer_screen.dart';
import 'package:dexor/features/audio/wav_flanger/wav_flanger_screen.dart';
import 'package:dexor/features/converters/torque/torque_screen.dart';
import 'package:dexor/features/developer_tools/robots_generator/robots_generator_screen.dart';
import 'package:dexor/features/datetime/meeting_planner/meeting_planner_screen.dart';
import 'package:dexor/features/image/image_channel_mixer/image_channel_mixer_screen.dart';
import 'package:dexor/features/security/basic_auth/basic_auth_screen.dart';
import 'package:dexor/features/developer_tools/html_jsx/html_jsx_screen.dart';
import 'package:dexor/features/developer_tools/box_shadow/box_shadow_screen.dart';
import 'package:dexor/features/datetime/sunrise_sunset/sunrise_sunset_screen.dart';
import 'package:dexor/features/security/secret_scanner/secret_scanner_screen.dart';
import 'package:dexor/features/developer_tools/htaccess_redirect/htaccess_redirect_screen.dart';
import 'package:dexor/features/developer_tools/flexbox/flexbox_screen.dart';
import 'package:dexor/features/developer_tools/text_shadow/text_shadow_screen.dart';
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
import 'package:dexor/features/audio/wav_filter/wav_filter_screen.dart';
import 'package:dexor/features/text_data/csv_join/csv_join_screen.dart';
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
import 'package:dexor/features/developer_tools/ascii_table/ascii_table_screen.dart';
import 'package:dexor/features/image/image_color_tint/image_color_tint_screen.dart';
import 'package:dexor/features/security/password_policy/password_policy_screen.dart';
import 'package:dexor/features/audio/wav_ping_pong_delay/wav_ping_pong_delay_screen.dart';
import 'package:dexor/features/converters/temperature/temperature_screen.dart';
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
import 'package:dexor/features/audio/aiff_wav/aiff_wav_screen.dart';
import 'package:dexor/features/image/png_chunks/png_chunks_screen.dart';
import 'package:dexor/features/security_tools/argon2id/argon2id_screen.dart';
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

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const DevToolsHubApp());

    // Verify that the app title is shown.
    expect(find.text('Dexor'), findsOneWidget);
  });

  testWidgets('PDF toolkit opens requested section', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: PdfToolkitScreen(initialTool: PdfToolId.redact)),
    );

    expect(find.text('PDF Toolkit'), findsOneWidget);
    expect(find.text('Security'), findsOneWidget);
    expect(find.text('Redact PDF'), findsAtLeastNWidgets(1));
    expect(find.text('Redaction mode'), findsOneWidget);
  });

  testWidgets('PDF toolkit exposes all new PDF tool chips', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.headerFooter),
      ),
    );
    expect(find.text('Headers & Footers'), findsAtLeastNWidgets(1));
    expect(find.text('Header left'), findsOneWidget);
  });

  testWidgets('OCR tool exposes searchable PDF option', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: PdfToolkitScreen(initialTool: PdfToolId.ocr)),
    );
    expect(find.text('Create searchable PDF'), findsOneWidget);
    expect(
      find.textContaining('invisible selectable text layer'),
      findsOneWidget,
    );
    expect(find.text('OCR script / language'), findsOneWidget);
  });

  testWidgets('Organize tools expose N-up, resize, and split options', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: PdfToolkitScreen(initialTool: PdfToolId.nUp)),
    );
    expect(find.text('Pages per sheet'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.resizePages),
      ),
    );
    expect(find.text('Resize mode'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.splitFiles),
      ),
    );
    expect(find.text('Split method'), findsOneWidget);
  });

  testWidgets('Attachments, annotation manager, and Bates tools render', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.attachments),
      ),
    );
    expect(find.text('Attachment action'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.annotationManager),
      ),
    );
    expect(find.text('Action'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(home: PdfToolkitScreen(initialTool: PdfToolId.bates)),
    );
    expect(find.text('Prefix'), findsOneWidget);
  });

  testWidgets('Insert PDF, link, and PDF/A tools render', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.insertPdf),
      ),
    );
    expect(find.text('Source pages to insert'), findsOneWidget);
    expect(find.text('Select source PDF'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(home: PdfToolkitScreen(initialTool: PdfToolId.addLink)),
    );
    expect(find.text('Link URL'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(home: PdfToolkitScreen(initialTool: PdfToolId.pdfA)),
    );
    expect(find.text('PDF/A conformance level'), findsOneWidget);
  });

  testWidgets('Custom page numbers and flatten annotations tools render', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.pageNumbers),
      ),
    );
    expect(find.text('Number format'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.flattenAnnotations),
      ),
    );
    expect(
      find.textContaining('keeping form fields editable'),
      findsAtLeastNWidgets(1),
    );
  });

  testWidgets('Conversion, link detection, trim, and bookmark split render', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.autoLink),
      ),
    );
    expect(find.text('Include website URLs'), findsOneWidget);
    expect(find.text('Include email addresses'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.trimMargins),
      ),
    );
    expect(find.text('Content threshold (%)'), findsOneWidget);
    expect(find.text('Padding (pt)'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.grayscale),
      ),
    );
    expect(find.text('Conversion mode'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.pdfToDocx),
      ),
    );
    expect(find.textContaining('Word (.docx)'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.splitByBookmarks),
      ),
    );
    expect(find.text('Bookmark level'), findsOneWidget);
  });

  testWidgets('Blank page, tile, Markdown, form data, and batch tools render', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.removeBlankPages),
      ),
    );
    expect(find.text('Background threshold (%)'), findsOneWidget);
    expect(find.text('Blank page ink tolerance (%)'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.tilePages),
      ),
    );
    expect(find.text('Grid columns'), findsOneWidget);
    expect(find.text('Grid rows'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.pdfToMarkdown),
      ),
    );
    expect(find.text('Detect headings'), findsOneWidget);
    expect(find.text('Insert page separators'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.formData),
      ),
    );
    expect(find.text('Form data action'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(home: PdfToolkitScreen(initialTool: PdfToolId.batch)),
    );
    expect(find.text('Batch operation'), findsOneWidget);
  });

  testWidgets('Bookmark, sanitize, TOC, and inspection tools render', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.mergeBookmarks),
      ),
    );
    expect(find.text('Select PDFs'), findsOneWidget);
    expect(find.textContaining('top-level bookmark'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.autoBookmarks),
      ),
    );
    expect(find.text('Minimum heading font size (pt)'), findsOneWidget);
    expect(find.text('Max bookmark levels'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(home: PdfToolkitScreen(initialTool: PdfToolId.toc)),
    );
    expect(find.text('Contents title'), findsOneWidget);
    expect(find.text('Include nested bookmarks'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.sanitize),
      ),
    );
    expect(find.text('Remove attachments'), findsOneWidget);
    expect(find.text('Remove form fields'), findsOneWidget);
    expect(find.text('Remove bookmarks'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.inspector),
      ),
    );
    expect(find.text('Password (if encrypted)'), findsOneWidget);
  });

  testWidgets('New utility tool screens render', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: CsvJsonScreen()));
    expect(find.text('CSV ↔ JSON'), findsAtLeastNWidgets(1));
    expect(find.text('Header row'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: JsonToModelsScreen()));
    expect(find.text('JSON to Models'), findsAtLeastNWidgets(1));
    expect(find.text('Root model name'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: LineSorterScreen()));
    expect(find.text('Line Sorter'), findsAtLeastNWidgets(1));
    expect(find.text('Sort order'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: ImageEffectsScreen()));
    expect(find.text('Image Effects'), findsAtLeastNWidgets(1));
    expect(find.text('Effect preset'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: FaviconGeneratorScreen()));
    expect(find.text('Favicon Generator'), findsAtLeastNWidgets(1));
    expect(find.text('Include favicon.ico'), findsOneWidget);
  });

  testWidgets('XML, number base, collage, blur, and flatten forms render', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: XmlFormatterScreen()));
    expect(find.text('XML Formatter'), findsAtLeastNWidgets(1));
    expect(find.text('Input XML'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(home: NumberBaseConverterScreen()),
    );
    expect(find.text('Number Base Converter'), findsAtLeastNWidgets(1));
    expect(find.text('From base'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: ImageCollageScreen()));
    expect(find.text('Image Collage'), findsAtLeastNWidgets(1));
    expect(find.text('Pick Images'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: ImageBlurScreen()));
    expect(find.text('Image Blur & Pixelate'), findsAtLeastNWidgets(1));
    expect(find.text('Pick Image'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(
        home: PdfToolkitScreen(initialTool: PdfToolId.flattenForms),
      ),
    );
    expect(
      find.textContaining('leaving annotations editable'),
      findsAtLeastNWidgets(1),
    );
  });

  testWidgets('Checksum, Markdown HTML, SQL, and color vision render', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: FileChecksumScreen()));
    expect(find.text('File Checksum'), findsAtLeastNWidgets(1));
    expect(find.text('Pick File'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: MarkdownHtmlScreen()));
    expect(find.text('Markdown to HTML'), findsAtLeastNWidgets(1));
    expect(find.text('Full HTML document'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: SqlFormatterScreen()));
    expect(find.text('SQL Formatter'), findsAtLeastNWidgets(1));
    expect(find.text('Format'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: ColorVisionScreen()));
    expect(find.text('Color Vision Simulator'), findsAtLeastNWidgets(1));
    expect(find.text('Simulation type'), findsOneWidget);
  });

  testWidgets(
    'Base32, replace, XML JSON, watermark, and target compress render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: Base32Screen()));
      expect(find.text('Base32 Encoder/Decoder'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TextReplaceScreen()));
      expect(find.text('Find & Replace'), findsAtLeastNWidgets(1));
      expect(find.text('Find'), findsOneWidget);
      expect(find.text('Replace with'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: XmlJsonScreen()));
      expect(find.text('XML ↔ JSON'), findsAtLeastNWidgets(1));
      expect(find.text('Root element'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageWatermarkScreen()));
      expect(find.text('Image Watermark'), findsAtLeastNWidgets(1));
      expect(find.text('Watermark text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(
          home: PdfToolkitScreen(initialTool: PdfToolId.compressTarget),
        ),
      );
      expect(find.text('Target size (KB)'), findsOneWidget);
    },
  );

  testWidgets('TOTP, TOML JSON, CSS, image compare, and barcode render', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: TotpScreen()));
    expect(find.text('TOTP Generator'), findsAtLeastNWidgets(1));
    expect(find.text('Base32 secret'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: TomlJsonScreen()));
    expect(find.text('TOML ↔ JSON'), findsAtLeastNWidgets(1));
    expect(find.text('TOML input'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: CssFormatterScreen()));
    expect(find.text('CSS Formatter'), findsAtLeastNWidgets(1));
    expect(find.text('CSS input'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: ImageCompareScreen()));
    expect(find.text('Image Compare'), findsAtLeastNWidgets(1));
    expect(find.text('Original image'), findsOneWidget);
    expect(find.text('Modified image'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: BarcodeGeneratorScreen()));
    expect(find.text('Barcode Generator'), findsAtLeastNWidgets(1));
    expect(find.text('Data to encode'), findsOneWidget);
  });

  testWidgets('Cipher, data extractor, image frame, HTML, JSONPath render', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: TextCipherScreen()));
    expect(find.text('Text Cipher'), findsAtLeastNWidgets(1));
    expect(find.text('Plain input'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: DataExtractorScreen()));
    expect(find.text('Data Extractor'), findsAtLeastNWidgets(1));
    expect(find.text('Text input'), findsOneWidget);
    expect(find.text('Extracted data'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: ImageFrameScreen()));
    expect(find.text('Image Border & Corners'), findsAtLeastNWidgets(1));
    expect(find.text('Border color (hex)'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: HtmlFormatterScreen()));
    expect(find.text('HTML Formatter'), findsAtLeastNWidgets(1));
    expect(find.text('HTML input'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: JsonPathScreen()));
    expect(find.text('JSONPath Tester'), findsAtLeastNWidgets(1));
    expect(find.text('JSONPath expression'), findsOneWidget);
    expect(find.text('JSON input'), findsOneWidget);
  });

  testWidgets(
    'JSON schema, Base58, Markdown table, ASCII, date calculator render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: JsonSchemaScreen()));
      expect(find.text('JSON Schema Validator'), findsAtLeastNWidgets(1));
      expect(find.text('Schema (JSON)'), findsOneWidget);
      expect(find.text('Instance (JSON)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Base58Screen()));
      expect(find.text('Base58 Encoder/Decoder'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MarkdownTableScreen()));
      expect(find.text('Markdown Table Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Table input'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageAsciiScreen()));
      expect(find.text('Image ASCII Art'), findsAtLeastNWidgets(1));
      expect(find.text('Character set'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: DateCalculatorScreen()));
      expect(find.text('Date Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Date Difference'), findsOneWidget);
      expect(find.text('Start date'), findsOneWidget);
    },
  );

  testWidgets('JSON diff, JWT builder, placeholder, TOC, frequency render', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: JsonDiffScreen()));
    expect(find.text('JSON Diff'), findsAtLeastNWidgets(1));
    expect(find.text('Original JSON'), findsOneWidget);
    expect(find.text('Modified JSON'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: JwtBuilderScreen()));
    expect(find.text('JWT Builder'), findsAtLeastNWidgets(1));
    expect(find.text('Payload (JSON)'), findsOneWidget);
    expect(find.text('Secret'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: ImagePlaceholderScreen()));
    expect(find.text('Image Placeholder'), findsAtLeastNWidgets(1));
    expect(find.text('Width'), findsOneWidget);
    expect(find.text('Label (optional)'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: MarkdownTocScreen()));
    expect(find.text('Markdown TOC Generator'), findsAtLeastNWidgets(1));
    expect(find.text('Markdown input'), findsOneWidget);
    expect(find.text('Max heading level'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: WordFrequencyScreen()));
    expect(find.text('Word Frequency Analyzer'), findsAtLeastNWidgets(1));
    expect(find.text('Text input'), findsOneWidget);
    expect(find.text('Top words'), findsOneWidget);
  });

  testWidgets(
    'URL codec, subnet, HTML to Markdown, palette, PDF text pages render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: UrlCodecScreen()));
      expect(find.text('URL Encoder/Decoder'), findsAtLeastNWidgets(1));
      expect(find.text('Encoding mode'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: SubnetCalculatorScreen()),
      );
      expect(find.text('IPv4 Subnet Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('IP / CIDR'), findsOneWidget);
      expect(find.text('Network address'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: HtmlToMarkdownScreen()));
      expect(find.text('HTML to Markdown'), findsAtLeastNWidgets(1));
      expect(find.text('HTML input'), findsOneWidget);
      expect(find.text('Markdown output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImagePaletteScreen()));
      expect(find.text('Image Palette Extractor'), findsAtLeastNWidgets(1));
      expect(find.text('Color count'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(
          home: PdfToolkitScreen(initialTool: PdfToolId.removeTextPages),
        ),
      );
      expect(find.text('Text or pattern'), findsOneWidget);
      expect(find.text('Whole words only'), findsOneWidget);
    },
  );

  testWidgets(
    'JSON lines, escaper, stitcher, passphrase, PDF Markdown render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: JsonLinesScreen()));
      expect(find.text('JSON Lines Converter'), findsAtLeastNWidgets(1));
      expect(find.text('JSON array input'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: StringEscaperScreen()));
      expect(find.text('String Escaper'), findsAtLeastNWidgets(1));
      expect(find.text('Escape mode'), findsOneWidget);
      expect(find.text('Raw input'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageStitcherScreen()));
      expect(find.text('Image Stitcher'), findsAtLeastNWidgets(1));
      expect(find.text('Direction'), findsOneWidget);
      expect(find.text('Alignment'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: PassphraseScreen()));
      expect(find.text('Passphrase Generator'), findsAtLeastNWidgets(1));
      expect(find.textContaining('Word count:'), findsOneWidget);
      expect(find.text('Separator'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(
          home: PdfToolkitScreen(initialTool: PdfToolId.markdownToPdf),
        ),
      );
      expect(find.text('Markdown content'), findsOneWidget);
    },
  );

  testWidgets(
    'Base85, HTTP status, cron builder, histogram, PDF text extraction render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: Base85Screen()));
      expect(find.text('Base85 Encoder/Decoder'), findsAtLeastNWidgets(1));
      expect(find.text('Base85 variant'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: HttpStatusScreen()));
      expect(find.text('HTTP Status Codes'), findsAtLeastNWidgets(1));
      expect(find.text('Search status code or name'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CronBuilderScreen()));
      expect(find.text('Cron Expression Builder'), findsAtLeastNWidgets(1));
      expect(find.text('Preset'), findsOneWidget);
      expect(find.text('Generated cron expression'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageHistogramScreen()));
      expect(find.text('Image Histogram'), findsAtLeastNWidgets(1));
      expect(find.text('Pick Image'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(
          home: PdfToolkitScreen(initialTool: PdfToolId.extractTextPages),
        ),
      );
      expect(find.text('Text or pattern'), findsOneWidget);
      expect(find.text('Whole words only'), findsOneWidget);
      expect(
        find.textContaining('Only pages whose text matches'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'JSON schema generator, Punycode, slug, SSH inspector, PDF duplicates render',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: JsonSchemaGeneratorScreen()),
      );
      expect(find.text('JSON Schema Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Schema title (optional)'), findsOneWidget);
      expect(find.text('JSON sample'), findsOneWidget);
      expect(find.text('Generated JSON Schema'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: PunycodeScreen()));
      expect(find.text('Punycode Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Unicode domain or label'), findsOneWidget);
      expect(find.text('Punycode output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: SlugGeneratorScreen()));
      expect(find.text('Slug Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Separator'), findsOneWidget);
      expect(find.text('Max length'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: SshKeyInspectorScreen()));
      expect(find.text('SSH Public Key Inspector'), findsAtLeastNWidgets(1));
      expect(find.text('OpenSSH public key'), findsOneWidget);
      expect(find.text('Key details'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(
          home: PdfToolkitScreen(initialTool: PdfToolId.removeDuplicatePages),
        ),
      );
      expect(
        find.textContaining('Pages are rendered locally and compared visually'),
        findsOneWidget,
      );
      expect(find.text('Remove duplicate pages'), findsOneWidget);
    },
  );

  testWidgets(
    'CSV SQL, Markdown lint, Quoted-Printable, color name, PDF odd/even render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: CsvSqlScreen()));
      expect(find.text('CSV to SQL Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Table name'), findsOneWidget);
      expect(find.text('Delimiter'), findsOneWidget);
      expect(find.text('CSV input'), findsOneWidget);
      expect(find.text('SQL output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MarkdownLintScreen()));
      expect(find.text('Markdown Lint'), findsAtLeastNWidgets(1));
      expect(find.text('Max line length'), findsOneWidget);
      expect(find.text('Markdown input'), findsOneWidget);
      expect(find.text('Lint report'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: QuotedPrintableScreen()));
      expect(
        find.text('Quoted-Printable Encoder/Decoder'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Line length'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Quoted-Printable output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ColorNameScreen()));
      expect(find.text('Color Name Finder'), findsAtLeastNWidgets(1));
      expect(find.text('Hex, RGB, or color name'), findsOneWidget);
      expect(find.text('CSS named colors (148)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(
          home: PdfToolkitScreen(initialTool: PdfToolId.splitOddEven),
        ),
      );
      expect(
        find.textContaining('Odd-numbered pages go into one PDF'),
        findsOneWidget,
      );
      expect(find.text('Split odd/even pages'), findsOneWidget);
    },
  );

  testWidgets(
    'Unit, Roman, chunker, MIME lookup, PDF interleave screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: UnitConverterScreen()));
      expect(find.text('Unit Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Category'), findsOneWidget);
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From'), findsOneWidget);
      expect(find.text('To'), findsOneWidget);
      expect(find.text('Result'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: RomanNumeralsScreen()));
      expect(find.text('Roman Numeral Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Number (1–3999)'), findsOneWidget);
      expect(find.text('Roman numeral'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TextChunkerScreen()));
      expect(find.text('Text Chunker'), findsAtLeastNWidgets(1));
      expect(find.text('Split by'), findsOneWidget);
      expect(find.text('Chunk size'), findsOneWidget);
      expect(find.text('Overlap'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Chunks'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MimeTypesScreen()));
      expect(find.text('MIME Type Lookup'), findsAtLeastNWidgets(1));
      expect(
        find.text('Search MIME type, extension, or description'),
        findsOneWidget,
      );
      expect(find.textContaining('MIME type(s)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(
          home: PdfToolkitScreen(initialTool: PdfToolId.interleavePdf),
        ),
      );
      expect(
        find.textContaining('Alternates pages from the primary PDF'),
        findsOneWidget,
      );
      expect(find.text('Select second PDF'), findsOneWidget);
      expect(find.text('Interleave PDFs'), findsAtLeastNWidgets(1));
    },
  );

  testWidgets(
    'Number words, age, Base62, ULID, PDF split-by-text screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: NumberWordsScreen()));
      expect(find.text('Number to Words Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Number'), findsOneWidget);
      expect(find.text('Words'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: AgeCalculatorScreen()));
      expect(find.text('Age Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Birth date (YYYY-MM-DD)'), findsOneWidget);
      expect(find.text('As of date (YYYY-MM-DD)'), findsOneWidget);
      expect(find.text('Age'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Base62Screen()));
      expect(find.text('Base62 Encoder/Decoder'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Base62 output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: UlidScreen()));
      expect(find.text('ULID Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Count'), findsOneWidget);
      expect(find.text('Generate ULIDs'), findsOneWidget);
      expect(find.text('Generated ULIDs'), findsOneWidget);
      expect(find.text('Inspect ULID'), findsOneWidget);
      expect(find.text('ULID details'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(
          home: PdfToolkitScreen(initialTool: PdfToolId.splitByText),
        ),
      );
      expect(find.text('Text or pattern'), findsOneWidget);
      expect(
        find.textContaining('Each matching page starts a new PDF segment'),
        findsOneWidget,
      );
      expect(find.text('Whole words only'), findsOneWidget);
      expect(find.text('Split by text'), findsOneWidget);
    },
  );

  testWidgets(
    'Image levels, Markdown table CSV, Data URI, Semver, PDF reverse render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: ImageLevelsScreen()));
      expect(find.text('Image Levels'), findsAtLeastNWidgets(1));
      expect(find.text('Pick Image'), findsOneWidget);
      expect(find.textContaining('Input black:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Levels'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Levels'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: MarkdownTableCsvScreen()),
      );
      expect(find.text('Markdown Table to CSV'), findsAtLeastNWidgets(1));
      expect(find.text('Delimiter'), findsOneWidget);
      expect(find.text('Include header row'), findsOneWidget);
      expect(find.text('Markdown input'), findsOneWidget);
      expect(find.text('CSV output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: DataUriScreen()));
      expect(find.text('Data URI Codec'), findsAtLeastNWidgets(1));
      expect(find.text('MIME type'), findsOneWidget);
      expect(find.text('Base64'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Data URI output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: SemverScreen()));
      expect(find.text('Semantic Version Tool'), findsAtLeastNWidgets(1));
      expect(find.text('Version A'), findsOneWidget);
      expect(find.text('Version B'), findsOneWidget);
      expect(find.text('Comparison'), findsOneWidget);
      expect(find.text('Version A details'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(
          home: PdfToolkitScreen(initialTool: PdfToolId.reversePages),
        ),
      );
      expect(
        find.textContaining('Save the pages from last to first'),
        findsOneWidget,
      );
      expect(find.text('Reverse page order'), findsOneWidget);
    },
  );

  testWidgets(
    'cURL converter, sharpen, week number, Vigenere, PDF split blank render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: CurlConverterScreen()));
      expect(find.text('cURL to Code Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Target language'), findsOneWidget);
      expect(find.text('cURL command'), findsOneWidget);
      expect(find.text('Generated code'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageSharpenScreen()));
      expect(find.text('Image Sharpen'), findsAtLeastNWidgets(1));
      expect(find.text('Pick Image'), findsOneWidget);
      expect(find.textContaining('Amount:'), findsOneWidget);
      expect(find.text('Apply Sharpen'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WeekNumberScreen()));
      expect(find.text('Week Number Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Date (YYYY-MM-DD)'), findsOneWidget);
      expect(find.text('ISO week'), findsOneWidget);
      expect(find.textContaining('Weekday'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: VigenereScreen()));
      expect(find.text('Vigenère Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Keyword'), findsOneWidget);
      expect(find.text('Decrypt'), findsOneWidget);
      expect(find.text('Plaintext'), findsOneWidget);
      expect(find.text('Ciphertext'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(
          home: PdfToolkitScreen(initialTool: PdfToolId.splitAtBlank),
        ),
      );
      expect(find.text('Background threshold (%)'), findsOneWidget);
      expect(find.text('Blank page ink tolerance (%)'), findsOneWidget);
      expect(
        find.textContaining('Blank pages are used as separators'),
        findsOneWidget,
      );
      expect(find.text('Split at blank pages'), findsOneWidget);
    },
  );

  testWidgets('MP3 tools render with expected controls', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Mp3CutterScreen()));
    expect(find.text('MP3 Cutter'), findsAtLeastNWidgets(1));
    expect(find.text('Pick MP3'), findsOneWidget);
    expect(find.text('Start time'), findsOneWidget);
    expect(find.text('End time'), findsOneWidget);
    expect(find.text('Cut MP3'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: Mp3MergerScreen()));
    expect(find.text('MP3 Merger'), findsAtLeastNWidgets(1));
    expect(find.text('Pick MP3 files'), findsOneWidget);
    expect(find.text('Merge MP3s'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: Mp3SplitterScreen()));
    expect(find.text('MP3 Splitter'), findsAtLeastNWidgets(1));
    expect(find.text('Pick MP3'), findsOneWidget);
    expect(find.text('Segment length'), findsOneWidget);
    expect(find.text('Split MP3'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: Mp3TagRemoverScreen()));
    expect(find.text('MP3 Tag Remover'), findsAtLeastNWidgets(1));
    expect(find.text('Pick MP3'), findsOneWidget);
    expect(find.text('Remove Tags'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: Mp3InfoScreen()));
    expect(find.text('MP3 Info Viewer'), findsAtLeastNWidgets(1));
    expect(find.text('Pick MP3'), findsOneWidget);
  });

  testWidgets('MP3 tag, cover, looper, and WAV tools render', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Mp3TagEditorScreen()));
    expect(find.text('MP3 Tag Editor'), findsAtLeastNWidgets(1));
    expect(find.text('Pick MP3'), findsOneWidget);
    expect(find.text('Title'), findsOneWidget);
    expect(find.text('Artist'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Save Tags'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Save Tags'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: Mp3CoverArtScreen()));
    expect(find.text('MP3 Cover Art'), findsAtLeastNWidgets(1));
    expect(find.text('Pick MP3'), findsOneWidget);
    expect(find.text('Pick Cover Image'), findsOneWidget);
    expect(find.text('Embed Cover'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: Mp3LooperScreen()));
    expect(find.text('MP3 Looper'), findsAtLeastNWidgets(1));
    expect(find.text('Pick MP3'), findsOneWidget);
    expect(find.text('Repeat count'), findsOneWidget);
    expect(find.text('Loop MP3'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: WavCutterScreen()));
    expect(find.text('WAV Cutter'), findsAtLeastNWidgets(1));
    expect(find.text('Pick WAV'), findsOneWidget);
    expect(find.text('Start time'), findsOneWidget);
    expect(find.text('End time'), findsOneWidget);
    expect(find.text('Cut WAV'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: WavMergerScreen()));
    expect(find.text('WAV Merger'), findsAtLeastNWidgets(1));
    expect(find.text('Pick WAV files'), findsOneWidget);
    expect(find.text('Merge WAVs'), findsOneWidget);
  });

  testWidgets('Base45, .env JSON, and new WAV tools render', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: Base45Screen()));
    expect(find.text('Base45 Encoder/Decoder'), findsAtLeastNWidgets(1));
    expect(find.text('Text input'), findsOneWidget);
    expect(find.text('Base45 output'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: EnvJsonScreen()));
    expect(find.text('.env ↔ JSON'), findsAtLeastNWidgets(1));
    expect(find.text('.env input'), findsOneWidget);
    expect(find.text('JSON output'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: WavSplitterScreen()));
    expect(find.text('WAV Splitter'), findsAtLeastNWidgets(1));
    expect(find.text('Pick WAV'), findsOneWidget);
    expect(find.text('Segment length'), findsOneWidget);
    expect(find.text('Split WAV'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: WavReverserScreen()));
    expect(find.text('WAV Reverser'), findsAtLeastNWidgets(1));
    expect(find.text('Pick WAV'), findsOneWidget);
    expect(find.text('Reverse WAV'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: WavNormalizerScreen()));
    expect(find.text('WAV Normalizer'), findsAtLeastNWidgets(1));
    expect(find.text('Pick WAV'), findsOneWidget);
    expect(find.text('Target peak level (%)'), findsOneWidget);
    expect(find.text('Normalize WAV'), findsOneWidget);
  });

  testWidgets('SQL extractor, readability, color, and WAV tools render', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: SqlInsertExtractorScreen()),
    );
    expect(find.text('SQL INSERT Extractor'), findsAtLeastNWidgets(1));
    expect(find.text('Output format'), findsOneWidget);
    expect(find.text('SQL input'), findsOneWidget);
    expect(find.text('CSV output'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: ReadabilityScreen()));
    expect(find.text('Text Readability Analyzer'), findsAtLeastNWidgets(1));
    expect(find.text('Text input'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Hello world.');
    await tester.pump();
    expect(find.text('Words'), findsOneWidget);
    expect(find.text('Sentences'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: ColorConverterScreen()));
    expect(find.text('Color Converter'), findsAtLeastNWidgets(1));
    expect(find.text('Color input'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '#ff0000');
    await tester.pump();
    expect(find.text('#FF0000'), findsOneWidget);
    expect(find.text('rgb(255, 0, 0)'), findsOneWidget);
    expect(find.text('HEX'), findsOneWidget);
    expect(find.text('RGB'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(home: WavChannelConverterScreen()),
    );
    expect(find.text('WAV Channel Converter'), findsAtLeastNWidgets(1));
    expect(find.text('Pick WAV'), findsOneWidget);
    expect(find.text('Target channels'), findsOneWidget);
    expect(find.text('Convert Channels'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: WavSilenceTrimmerScreen()));
    expect(find.text('WAV Silence Trimmer'), findsAtLeastNWidgets(1));
    expect(find.text('Pick WAV'), findsOneWidget);
    expect(find.text('Silence threshold (dB)'), findsOneWidget);
    expect(find.text('Trim Silence'), findsOneWidget);
  });

  testWidgets(
    'Base91, NanoID, HTTP headers, date formatter, and WAV fader render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: Base91Screen()));
      expect(find.text('Base91 Encoder/Decoder'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Base91 output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: NanoIdScreen()));
      expect(find.text('NanoID Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Size'), findsOneWidget);
      expect(find.text('Count'), findsOneWidget);
      expect(find.text('Alphabet'), findsOneWidget);
      expect(find.text('Generate NanoIDs'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: HttpHeaderParserScreen()),
      );
      expect(find.text('HTTP Header Parser'), findsAtLeastNWidgets(1));
      expect(find.text('Raw HTTP input'), findsOneWidget);
      expect(find.text('Parsed JSON'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: DateFormatterScreen()));
      expect(find.text('Date Formatter'), findsAtLeastNWidgets(1));
      expect(find.text('Date input'), findsOneWidget);
      expect(find.text('Format pattern'), findsOneWidget);
      expect(find.text('ISO 8601 (UTC)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavFaderScreen()));
      expect(find.text('WAV Fader'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Fade in (seconds)'), findsOneWidget);
      expect(find.text('Fade out (seconds)'), findsOneWidget);
      expect(find.text('Apply Fade'), findsOneWidget);
    },
  );

  testWidgets(
    'YAML formatter, IPv6, HTML table, NATO, and WAV bit depth render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: YamlFormatterScreen()));
      expect(find.text('YAML Formatter'), findsAtLeastNWidgets(1));
      expect(find.text('YAML input'), findsOneWidget);
      expect(find.text('Formatted YAML'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Ipv6SubnetScreen()));
      expect(find.text('IPv6 Subnet Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('IPv6 address or CIDR'), findsOneWidget);
      expect(find.text('Compressed'), findsOneWidget);
      expect(find.text('Network'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: HtmlTableScreen()));
      expect(find.text('HTML Table ↔ CSV'), findsAtLeastNWidgets(1));
      expect(find.text('Delimiter'), findsOneWidget);
      expect(find.text('HTML input'), findsOneWidget);
      expect(find.text('CSV output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: NatoPhoneticScreen()));
      expect(find.text('NATO Phonetic Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Phonetic output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavBitDepthScreen()));
      expect(find.text('WAV Bit Depth Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Target format'), findsOneWidget);
      expect(find.text('Convert Format'), findsOneWidget);
    },
  );

  testWidgets(
    'GraphQL, User-Agent, scientific notation, image Base64, and WAV resampler render',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: GraphQlFormatterScreen()),
      );
      expect(find.text('GraphQL Formatter'), findsAtLeastNWidgets(1));
      expect(find.text('GraphQL input'), findsOneWidget);
      expect(find.text('Formatted GraphQL'), findsOneWidget);
      expect(find.text('Minify'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: UserAgentParserScreen()));
      expect(find.text('User-Agent Parser'), findsAtLeastNWidgets(1));
      expect(find.text('User-Agent string'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ScientificNotationScreen()),
      );
      expect(
        find.text('Scientific Notation Converter'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Number input'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageBase64Screen()));
      expect(find.text('Image to Base64'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavResamplerScreen()));
      expect(find.text('WAV Resampler'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Target sample rate (Hz)'), findsOneWidget);
      expect(find.text('Resample WAV'), findsOneWidget);
    },
  );

  testWidgets(
    'Chmod, CSV profiler, business days, WAV info, and WAV looper render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: ChmodCalculatorScreen()));
      expect(find.text('Chmod Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Octal or symbolic mode'), findsOneWidget);
      expect(find.text('Permissions'), findsOneWidget);
      expect(find.text('Setuid'), findsOneWidget);
      expect(find.text('Owner'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CsvProfilerScreen()));
      expect(find.text('CSV Profiler'), findsAtLeastNWidgets(1));
      expect(find.text('CSV input'), findsOneWidget);
      expect(find.text('Delimiter'), findsOneWidget);
      expect(find.text('Has header'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: BusinessDaysScreen()));
      expect(find.text('Business Days Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Calculation mode'), findsOneWidget);
      expect(find.text('Start date'), findsAtLeastNWidgets(1));
      expect(find.text('End date'), findsOneWidget);
      expect(find.text('Holidays (optional)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavInfoScreen()));
      expect(find.text('WAV Info Viewer'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavLooperScreen()));
      expect(find.text('WAV Looper'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Repeat count'), findsOneWidget);
      expect(find.text('Loop WAV'), findsOneWidget);
    },
  );

  testWidgets(
    'PKCE, CSS units, WAV mixer, bionic reading, and Base64 image render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: PkceGeneratorScreen()));
      expect(find.text('OAuth PKCE Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Verifier length'), findsOneWidget);
      expect(find.text('Challenge method'), findsAtLeastNWidgets(1));
      expect(find.text('Generate PKCE pair'), findsOneWidget);
      expect(find.text('Code verifier'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: CssUnitConverterScreen()),
      );
      expect(find.text('CSS Unit Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('Source unit'), findsOneWidget);
      expect(find.text('Root font size (px)'), findsOneWidget);
      expect(find.text('Parent font size (px)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavMixerScreen()));
      expect(find.text('WAV Mixer'), findsAtLeastNWidgets(1));
      expect(find.text('Pick track A'), findsOneWidget);
      expect(find.text('Pick track B'), findsOneWidget);
      expect(find.text('Track A gain'), findsOneWidget);
      expect(find.text('Track B gain'), findsOneWidget);
      expect(find.text('Normalize peak'), findsOneWidget);
      expect(find.text('Mix WAVs'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: BionicReadingScreen()));
      expect(find.text('Bionic Reading Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Output format'), findsAtLeastNWidgets(1));
      expect(find.text('Markdown'), findsAtLeastNWidgets(1));
      expect(find.text('HTML'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Bionic output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Base64ToImageScreen()));
      expect(find.text('Base64 to Image'), findsAtLeastNWidgets(1));
      expect(find.text('Base64 or data URI'), findsOneWidget);
    },
  );

  testWidgets(
    'Gitignore, aspect ratio, color mixer, WAV tone, and rail fence render',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: GitignoreGeneratorScreen()),
      );
      expect(find.text('Gitignore Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Templates'), findsOneWidget);
      expect(find.text('Flutter'), findsOneWidget);
      expect(find.text('Custom patterns'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: AspectRatioScreen()));
      expect(find.text('Aspect Ratio Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Presets'), findsOneWidget);
      expect(find.text('16:9'), findsAtLeastNWidgets(1));
      expect(find.text('Width'), findsOneWidget);
      expect(find.text('Height'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ColorMixerScreen()));
      expect(find.text('Color Mixer'), findsAtLeastNWidgets(1));
      expect(find.text('First color'), findsOneWidget);
      expect(find.text('Second color'), findsOneWidget);
      expect(find.text('Mix weight (%)'), findsOneWidget);
      expect(find.text('Mixed hex'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavToneGeneratorScreen()),
      );
      expect(find.text('WAV Tone Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Frequency (Hz)'), findsOneWidget);
      expect(find.text('Duration (seconds)'), findsOneWidget);
      expect(find.text('Sample rate (Hz)'), findsOneWidget);
      expect(find.text('Amplitude (0–1)'), findsOneWidget);
      expect(find.text('Waveform'), findsOneWidget);
      expect(find.text('Generate tone'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: RailFenceScreen()));
      expect(find.text('Rail Fence Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Rails'), findsOneWidget);
      expect(find.text('Decrypt'), findsOneWidget);
      expect(find.text('Plaintext'), findsOneWidget);
      expect(find.text('Ciphertext'), findsOneWidget);
    },
  );

  testWidgets(
    'Plist JSON, download time, metadata remover, WAV volume, and CSV dedup render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: PlistJsonScreen()));
      expect(find.text('Plist ↔ JSON'), findsAtLeastNWidgets(1));
      expect(find.text('Plist XML'), findsOneWidget);
      expect(find.text('JSON'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: DownloadTimeScreen()));
      expect(find.text('Download Time Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('File size'), findsOneWidget);
      expect(find.text('Size unit'), findsOneWidget);
      expect(find.text('Speed'), findsOneWidget);
      expect(find.text('Speed unit'), findsOneWidget);
      expect(find.text('Estimated time'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageMetadataRemoverScreen()),
      );
      expect(find.text('Image Metadata Remover'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      expect(find.text('Remove metadata'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavVolumeScreen()));
      expect(find.text('WAV Volume Changer'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Gain (dB)'), findsOneWidget);
      expect(find.text('Apply Gain'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CsvDeduplicatorScreen()));
      expect(find.text('CSV Deduplicator'), findsAtLeastNWidgets(1));
      expect(find.text('CSV input'), findsOneWidget);
      expect(find.text('Delimiter'), findsOneWidget);
      expect(find.text('Has header'), findsOneWidget);
      expect(find.text('Ignore case'), findsOneWidget);
      expect(find.text('Trim whitespace'), findsOneWidget);
    },
  );

  testWidgets(
    'Text redactor, color temperature, INI JSON, WAV DC offset, and image duotone render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: TextRedactorScreen()));
      expect(find.text('Text Redactor'), findsAtLeastNWidgets(1));
      expect(find.text('Replacement style'), findsOneWidget);
      expect(find.text('Emails'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Redacted output'), findsOneWidget);
      expect(find.text('0 redactions'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ColorTemperatureScreen()),
      );
      expect(find.text('Color Temperature Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Kelvin'), findsAtLeastNWidgets(1));
      expect(find.text('2700K'), findsOneWidget);
      expect(find.text('HEX'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: IniJsonScreen()));
      expect(find.text('INI ↔ JSON'), findsAtLeastNWidgets(1));
      expect(find.text('INI'), findsOneWidget);
      expect(find.text('JSON'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavDcOffsetScreen()));
      expect(find.text('WAV DC Offset Remover'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Remove DC Offset'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageDuotoneScreen()));
      expect(find.text('Image Duotone'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Shadow color'), findsOneWidget);
      expect(find.text('Highlight color'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      expect(find.text('Apply Duotone'), findsOneWidget);
    },
  );

  testWidgets(
    'Meme generator, WAV waveform, PBKDF2, fake data, and work hours render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: ImageMemeScreen()));
      expect(find.text('Image Meme Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Top text'), findsOneWidget);
      expect(find.text('Bottom text'), findsOneWidget);
      expect(find.text('Text size'), findsOneWidget);
      expect(find.text('Uppercase'), findsOneWidget);
      expect(find.text('Generate Meme'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavWaveformScreen()));
      expect(find.text('WAV Waveform Visualizer'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Width (pixels)'), findsOneWidget);
      expect(find.text('Height (pixels)'), findsOneWidget);
      expect(find.text('Style'), findsOneWidget);
      expect(find.text('Generate Waveform'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Pbkdf2Screen()));
      expect(find.text('PBKDF2 Key Derivation'), findsAtLeastNWidgets(1));
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Salt'), findsOneWidget);
      expect(find.text('Hash algorithm'), findsOneWidget);
      expect(find.text('Salt encoding'), findsOneWidget);
      expect(find.text('Iterations'), findsOneWidget);
      expect(find.text('Key length (bytes)'), findsOneWidget);
      expect(find.text('Derive Key'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: FakeDataScreen()));
      expect(find.text('Fake Data Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Count'), findsOneWidget);
      expect(find.text('Seed'), findsOneWidget);
      expect(find.text('Fields'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      expect(find.text('Generate Data'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WorkHoursScreen()));
      expect(find.text('Work Hours Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Start'), findsOneWidget);
      expect(find.text('End'), findsOneWidget);
      expect(find.text('Break (minutes)'), findsOneWidget);
      expect(find.text('Hourly rate'), findsOneWidget);
      expect(find.text('Worked time'), findsOneWidget);
    },
  );

  testWidgets(
    'JSON5 converter, CSV filter sort, color difference, WAV echo, and image vignette render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: Json5ConverterScreen()));
      expect(find.text('JSON5 to JSON'), findsAtLeastNWidgets(1));
      expect(find.text('JSON5'), findsOneWidget);
      expect(find.text('JSON'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CsvFilterSortScreen()));
      expect(find.text('CSV Filter & Sort'), findsAtLeastNWidgets(1));
      expect(find.text('CSV input'), findsOneWidget);
      expect(find.text('Delimiter'), findsOneWidget);
      expect(find.text('Has header'), findsOneWidget);
      expect(find.text('Case sensitive'), findsOneWidget);
      expect(find.text('Filter column'), findsOneWidget);
      expect(find.text('Filter operator'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ColorDifferenceScreen()));
      expect(find.text('Color Difference Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('First color'), findsOneWidget);
      expect(find.text('Second color'), findsOneWidget);
      expect(find.text('Delta E (CIE76)'), findsOneWidget);
      expect(find.text('Delta E (CIEDE2000)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavEchoScreen()));
      expect(find.text('WAV Echo'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Delay (ms)'), findsOneWidget);
      expect(find.text('Feedback'), findsOneWidget);
      expect(find.text('Wet mix'), findsOneWidget);
      expect(find.text('Apply Echo'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageVignetteScreen()));
      expect(find.text('Image Vignette'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Strength'), findsOneWidget);
      expect(find.textContaining('Radius'), findsOneWidget);
      expect(find.text('Vignette color'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      expect(find.text('Apply Vignette'), findsOneWidget);
    },
  );

  testWidgets(
    'CRC32, CSV group aggregate, Playfair, WAV speed, and image posterize render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: Crc32Screen()));
      expect(find.text('CRC32 Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Input format'), findsOneWidget);
      expect(find.text('Input'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '123456789');
      await tester.pump();
      expect(find.text('CBF43926'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: CsvGroupAggregateScreen()),
      );
      expect(find.text('CSV Group & Aggregate'), findsAtLeastNWidgets(1));
      expect(find.text('CSV input'), findsOneWidget);
      expect(find.text('Delimiter'), findsOneWidget);
      expect(find.text('Has header'), findsOneWidget);
      expect(find.text('Group column'), findsOneWidget);
      expect(find.text('Value column'), findsOneWidget);
      expect(find.text('Aggregate'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: PlayfairScreen()));
      expect(find.text('Playfair Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Key'), findsOneWidget);
      expect(find.text('Input'), findsOneWidget);
      expect(find.text('Encrypt'), findsAtLeastNWidgets(1));
      expect(find.text('Decrypt'), findsAtLeastNWidgets(1));
      expect(find.text('Output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavSpeedScreen()));
      expect(find.text('WAV Speed Changer'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('0.5x'), findsOneWidget);
      expect(find.text('2x'), findsOneWidget);
      expect(find.text('Speed (x)'), findsOneWidget);
      expect(find.text('Change Speed'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImagePosterizeScreen()));
      expect(find.text('Image Posterize'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Levels'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      expect(find.text('Apply Posterize'), findsOneWidget);
    },
  );

  testWidgets(
    'JSON flatten, HOTP, moon phase, image edges, and WAV tremolo render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: JsonFlattenScreen()));
      expect(find.text('JSON Flatten & Unflatten'), findsAtLeastNWidgets(1));
      expect(find.text('Key separator'), findsOneWidget);
      expect(find.text('Nested JSON'), findsOneWidget);
      expect(find.text('Flat JSON'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: HotpScreen()));
      expect(find.text('HOTP Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Base32 secret'), findsOneWidget);
      expect(find.text('Counter'), findsOneWidget);
      expect(find.text('Digits'), findsOneWidget);
      expect(find.text('Algorithm'), findsOneWidget);
      expect(find.text('HOTP code'), findsOneWidget);
      expect(find.text('755224'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MoonPhaseScreen()));
      expect(find.text('Moon Phase Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Date'), findsOneWidget);
      expect(find.text('Time'), findsOneWidget);
      expect(find.text('Moon phase'), findsOneWidget);
      expect(find.text('Illumination'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageEdgeDetectorScreen()),
      );
      expect(find.text('Image Edge Detector'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Style'), findsOneWidget);
      expect(find.textContaining('Threshold'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      expect(find.text('Detect Edges'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavTremoloScreen()));
      expect(find.text('WAV Tremolo'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Rate (Hz)'), findsOneWidget);
      expect(find.text('Depth'), findsOneWidget);
      expect(find.text('Waveform'), findsOneWidget);
      expect(find.text('Apply Tremolo'), findsOneWidget);
    },
  );

  testWidgets(
    'JSON deep merge, Markdown table formatter, image hue shift, WAV noise gate, and PPI calculator render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: JsonMergeScreen()));
      expect(find.text('JSON Deep Merge'), findsAtLeastNWidgets(1));
      expect(find.text('Base JSON'), findsOneWidget);
      expect(find.text('Override JSON'), findsOneWidget);
      expect(find.text('Array strategy'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: MarkdownTableFormatterScreen()),
      );
      expect(find.text('Markdown Table Formatter'), findsAtLeastNWidgets(1));
      expect(find.text('Markdown table'), findsOneWidget);
      expect(find.text('Alignment'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageHueShiftScreen()));
      expect(find.text('Image Hue Shift'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Hue shift'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      expect(find.text('Apply Hue Shift'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavNoiseGateScreen()));
      expect(find.text('WAV Noise Gate'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Threshold (dB)'), findsOneWidget);
      expect(find.text('Attack (ms)'), findsOneWidget);
      expect(find.text('Release (ms)'), findsOneWidget);
      expect(find.text('Apply Noise Gate'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: PpiCalculatorScreen()));
      expect(find.text('PPI Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Width (pixels)'), findsOneWidget);
      expect(find.text('Height (pixels)'), findsOneWidget);
      expect(find.text('Diagonal (inches)'), findsOneWidget);
      expect(find.text('Pixel density'), findsOneWidget);
    },
  );

  testWidgets(
    'CSV transpose, image threshold, WAV compressor, HMAC, and JSON patch render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: CsvTransposeScreen()));
      expect(find.text('CSV Transpose'), findsAtLeastNWidgets(1));
      expect(find.text('CSV input'), findsOneWidget);
      expect(find.text('Delimiter'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageThresholdScreen()));
      expect(find.text('Image Threshold'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Threshold:'), findsOneWidget);
      expect(find.text('Invert'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      expect(find.text('Apply Threshold'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavCompressorScreen()));
      expect(find.text('WAV Compressor'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Threshold (dB)'), findsOneWidget);
      expect(find.text('Ratio'), findsOneWidget);
      expect(find.text('Attack (ms)'), findsOneWidget);
      expect(find.text('Release (ms)'), findsOneWidget);
      expect(find.text('Makeup gain (dB)'), findsOneWidget);
      expect(find.text('Apply Compressor'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: HmacScreen()));
      expect(find.text('HMAC Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Message'), findsOneWidget);
      expect(find.text('Key'), findsOneWidget);
      expect(find.text('Algorithm'), findsOneWidget);
      expect(find.text('Key format'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: JsonPatchScreen()));
      expect(find.text('JSON Patch Applier'), findsAtLeastNWidgets(1));
      expect(find.text('Document JSON'), findsOneWidget);
      expect(find.text('Patch JSON'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);
    },
  );

  testWidgets(
    'Sleep cycle, cooking converter, emboss, noise generator, and line endings render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: SleepCycleScreen()));
      expect(find.text('Sleep Cycle Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Fall asleep (minutes)'), findsOneWidget);
      expect(find.text('Recommended bedtimes'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: CookingConverterScreen()),
      );
      expect(
        find.text('Cooking Measurement Converter'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Ingredient'), findsOneWidget);
      expect(find.text('Amount'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      expect(find.text('To unit'), findsOneWidget);
      expect(find.text('Converted amount'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageEmbossScreen()));
      expect(find.text('Image Emboss'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Strength:'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      expect(find.text('Apply Emboss'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavNoiseGeneratorScreen()),
      );
      expect(find.text('WAV Noise Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Duration (seconds)'), findsOneWidget);
      expect(find.text('Sample rate (Hz)'), findsOneWidget);
      expect(find.text('Bit depth'), findsOneWidget);
      expect(find.text('Channels'), findsOneWidget);
      expect(find.text('Noise color'), findsOneWidget);
      expect(find.text('Amplitude'), findsOneWidget);
      expect(find.text('Seed'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Generate Noise'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Generate Noise'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: LineEndingConverterScreen()),
      );
      expect(find.text('Line Ending Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Convert to'), findsOneWidget);
      expect(find.text('Converted text'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Ready'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ready'), findsOneWidget);
    },
  );

  testWidgets(
    'Fuel economy, Bacon cipher, image dither, WAV bitcrusher, and text wrapper render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: FuelEconomyScreen()));
      expect(find.text('Fuel Economy Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      expect(find.text('Equivalent fuel economy'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: BaconCipherScreen()));
      expect(find.text('Bacon Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Alphabet'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Result'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageDitherScreen()));
      expect(find.text('Image Dither'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Dither mode'), findsOneWidget);
      expect(find.textContaining('Threshold:'), findsOneWidget);
      expect(find.text('Invert'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Dither'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Dither'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavBitcrusherScreen()));
      expect(find.text('WAV Bitcrusher'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Bit depth'), findsOneWidget);
      expect(find.text('Sample hold'), findsOneWidget);
      expect(find.textContaining('Mix:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Bitcrusher'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Bitcrusher'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TextWrapperScreen()));
      expect(find.text('Text Wrapper'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Width'), findsOneWidget);
      expect(find.text('Break long words'), findsOneWidget);
      expect(find.text('Reflow paragraphs'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Wrapped text'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Wrapped text'), findsOneWidget);
    },
  );

  testWidgets(
    'Text cleaner, APCA contrast, Julian date, image noise, and WAV ring modulator render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: TextCleanerScreen()));
      expect(find.text('Text Cleaner'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Trim lines'), findsOneWidget);
      expect(find.text('Collapse spaces'), findsOneWidget);
      expect(find.text('Remove empty lines'), findsOneWidget);
      expect(find.text('Collapse blank lines'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Cleaned text'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Cleaned text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ApcaContrastScreen()));
      expect(find.text('APCA Contrast Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Text color'), findsOneWidget);
      expect(find.text('Background color'), findsOneWidget);
      expect(find.text('APCA Lc'), findsOneWidget);
      expect(find.text('Usage guidance'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: JulianDateScreen()));
      expect(find.text('Julian Date Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Date'), findsOneWidget);
      expect(find.text('Time'), findsOneWidget);
      expect(find.text('Julian Day values'), findsOneWidget);
      expect(find.text('Julian Day (JD)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageNoiseScreen()));
      expect(find.text('Image Noise'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Noise mode'), findsOneWidget);
      expect(find.textContaining('Strength:'), findsOneWidget);
      expect(find.text('Seed'), findsOneWidget);
      expect(find.text('Monochrome'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Noise'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Noise'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavRingModulatorScreen()),
      );
      expect(find.text('WAV Ring Modulator'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Frequency (Hz)'), findsOneWidget);
      expect(find.textContaining('Mix:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Ring Modulator'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Ring Modulator'), findsOneWidget);
    },
  );

  testWidgets(
    'Shamir sharing, Gray code, image bloom, WAV distortion, and query string render',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: ShamirSecretSharingScreen()),
      );
      expect(find.text('Shamir Secret Sharing'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Secret text'), findsOneWidget);
      expect(find.text('Shares'), findsOneWidget);
      expect(find.text('Threshold'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'hello');
      await tester.scrollUntilVisible(
        find.text('Split Secret'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Split Secret'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Generated shares'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Generated shares'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: GrayCodeScreen()));
      expect(find.text('Gray Code Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Bit string'), findsOneWidget);
      expect(find.text('Converted value'), findsOneWidget);
      expect(find.text('Gray code'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageBloomScreen()));
      expect(find.text('Image Bloom'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Threshold:'), findsOneWidget);
      expect(find.text('Radius'), findsOneWidget);
      expect(find.textContaining('Intensity:'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Bloom'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Bloom'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavDistortionScreen()));
      expect(find.text('WAV Distortion'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Distortion mode'), findsOneWidget);
      expect(find.text('Drive (dB)'), findsOneWidget);
      expect(find.textContaining('Mix:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Distortion'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Distortion'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: QueryStringJsonScreen()));
      expect(find.text('Query String ↔ JSON'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Input'), findsOneWidget);
      expect(find.text('Output'), findsOneWidget);
    },
  );

  testWidgets(
    'Frequency, Polybius, chromatic aberration, WAV chorus, and shell quote render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: FrequencyScreen()));
      expect(find.text('Frequency Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      expect(find.text('Equivalent frequency'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Period'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Period'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: PolybiusScreen()));
      expect(find.text('Polybius Square Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Result'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageChromaticAberrationScreen()),
      );
      expect(find.text('Image Chromatic Aberration'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Offset:'), findsOneWidget);
      expect(find.text('Vertical'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Aberration'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Aberration'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavChorusScreen()));
      expect(find.text('WAV Chorus'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Rate (Hz)'), findsOneWidget);
      expect(find.text('Depth (ms)'), findsOneWidget);
      expect(find.text('Delay (ms)'), findsOneWidget);
      expect(find.textContaining('Mix:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Chorus'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Chorus'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ShellQuoteScreen()));
      expect(find.text('Shell Quote Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Input'), findsOneWidget);
      expect(find.text('Output'), findsOneWidget);
    },
  );

  testWidgets(
    'Braille, oil paint, stereo widener, meta tags, and CSV merger render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: BrailleScreen()));
      expect(find.text('Braille Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Result'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageOilPaintScreen()));
      expect(find.text('Image Oil Paint'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Radius:'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Oil Paint'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Oil Paint'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavStereoWidenerScreen()),
      );
      expect(find.text('WAV Stereo Widener'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.textContaining('Width:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Stereo Widener'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Stereo Widener'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MetaTagsScreen()));
      expect(find.text('HTML Meta Tag Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Page title'), findsOneWidget);
      expect(find.text('Description'), findsOneWidget);
      expect(find.text('Canonical URL'), findsOneWidget);
      expect(find.text('Theme color'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Generated meta tags'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Generated meta tags'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CsvMergerScreen()));
      expect(find.text('CSV Merger'), findsAtLeastNWidgets(1));
      expect(find.text('First CSV'), findsOneWidget);
      expect(find.text('Second CSV'), findsOneWidget);
      expect(find.text('Delimiter'), findsOneWidget);
      expect(find.text('Has headers'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Merged CSV'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Merged CSV'), findsOneWidget);
    },
  );

  testWidgets(
    'Glob tester, image swirl, WAV limiter, power converter, and random bytes render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: GlobTesterScreen()));
      expect(find.text('Glob Pattern Tester'), findsAtLeastNWidgets(1));
      expect(find.text('Glob pattern'), findsOneWidget);
      expect(find.text('Paths'), findsOneWidget);
      expect(find.text('Case sensitive'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Matching paths'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Matching paths'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageSwirlScreen()));
      expect(find.text('Image Swirl'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Angle:'), findsOneWidget);
      expect(find.textContaining('Radius:'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Swirl'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Swirl'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavLimiterScreen()));
      expect(find.text('WAV Limiter'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Ceiling (dB)'), findsOneWidget);
      expect(find.text('Release (ms)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Limiter'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Limiter'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: PowerScreen()));
      expect(find.text('Power Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      expect(find.text('Equivalent power'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: RandomBytesScreen()));
      expect(
        find.text('Secure Random Bytes Generator'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Byte count'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      await tester.tap(find.text('Generate Bytes'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Generated bytes'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Generated bytes'), findsOneWidget);
    },
  );

  testWidgets(
    'JSON pointer, A1Z26, color replacer, WAV flanger, and torque converter render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: JsonPointerScreen()));
      expect(find.text('JSON Pointer Evaluator'), findsAtLeastNWidgets(1));
      expect(find.text('Document JSON'), findsOneWidget);
      expect(find.text('JSON Pointer'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Resolved value'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Resolved value'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: A1Z26Screen()));
      expect(find.text('A1Z26 Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Result'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageColorReplacerScreen()),
      );
      expect(find.text('Image Color Replacer'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Target color'), findsOneWidget);
      expect(find.text('Replacement color'), findsOneWidget);
      expect(find.textContaining('Tolerance:'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Replace Color'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Replace Color'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavFlangerScreen()));
      expect(find.text('WAV Flanger'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Rate (Hz)'), findsOneWidget);
      expect(find.text('Depth (ms)'), findsOneWidget);
      expect(find.text('Delay (ms)'), findsOneWidget);
      expect(find.textContaining('Feedback:'), findsOneWidget);
      expect(find.textContaining('Mix:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Flanger'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Flanger'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TorqueScreen()));
      expect(find.text('Torque Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      expect(find.text('Equivalent torque'), findsOneWidget);
    },
  );

  testWidgets(
    'Robots generator, meeting planner, channel mixer, WAV filter, and CSV join render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: RobotsGeneratorScreen()));
      expect(find.text('Robots.txt Generator'), findsAtLeastNWidgets(1));
      expect(find.text('User agents'), findsOneWidget);
      expect(find.text('Disallow paths'), findsOneWidget);
      expect(find.text('Allow paths'), findsOneWidget);
      expect(find.text('Crawl-delay (seconds)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Generated robots.txt'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Generated robots.txt'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MeetingPlannerScreen()));
      expect(find.text('Timezone Meeting Planner'), findsAtLeastNWidgets(1));
      expect(find.text('Date'), findsOneWidget);
      expect(find.text('Time'), findsOneWidget);
      expect(find.text('Base timezone'), findsOneWidget);
      expect(find.text('Participant timezones'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Participant times'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Participant times'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageChannelMixerScreen()),
      );
      expect(find.text('Image Channel Mixer'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Red:'), findsOneWidget);
      expect(find.textContaining('Green:'), findsOneWidget);
      expect(find.textContaining('Blue:'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Channel Mixer'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Channel Mixer'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavFilterScreen()));
      expect(find.text('WAV Filter'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Filter mode'), findsOneWidget);
      expect(find.text('Cutoff (Hz)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Filter'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Filter'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CsvJoinScreen()));
      expect(find.text('CSV Join'), findsAtLeastNWidgets(1));
      expect(find.text('First CSV'), findsOneWidget);
      expect(find.text('Second CSV'), findsOneWidget);
      expect(find.text('Join key'), findsOneWidget);
      expect(find.text('Join type'), findsOneWidget);
      expect(find.text('Delimiter'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Joined CSV'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Joined CSV'), findsOneWidget);
    },
  );

  testWidgets(
    'Basic auth, halftone, reverb, data rate, and markdown screens render',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: BasicAuthScreen()));
      expect(find.text('Basic Auth Header Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Username'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Authorization header'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Authorization header'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageHalftoneScreen()));
      expect(find.text('Image Halftone'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Cell size:'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Halftone'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Halftone'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavReverbScreen()));
      expect(find.text('WAV Reverb'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.textContaining('Room size:'), findsOneWidget);
      expect(find.textContaining('Damping:'), findsOneWidget);
      expect(find.textContaining('Mix:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Reverb'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Reverb'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: DataRateScreen()));
      expect(find.text('Data Rate Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Equivalent data rate'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Equivalent data rate'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MarkdownPlainScreen()));
      expect(find.text('Markdown to Plain Text'), findsAtLeastNWidgets(1));
      expect(find.text('Markdown input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Plain text'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Plain text'), findsOneWidget);
    },
  );

  testWidgets(
    'HTML to JSX, subtitle, invert, vocal remover, and data size screens render',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: HtmlJsxScreen()));
      expect(find.text('HTML to JSX Converter'), findsAtLeastNWidgets(1));
      expect(find.text('HTML input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('JSX output'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('JSX output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: SubtitleConverterScreen()),
      );
      expect(find.text('Subtitle Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Conversion'), findsOneWidget);
      expect(find.text('Subtitle input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Converted subtitles'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Converted subtitles'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageInvertScreen()));
      expect(find.text('Image Invert'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Invert alpha channel'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Invert'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Invert'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavVocalRemoverScreen()));
      expect(find.text('WAV Vocal Remover'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Mode'), findsOneWidget);
      expect(find.textContaining('Strength:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Vocal Remover'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Vocal Remover'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: DataSizeScreen()));
      expect(find.text('Data Size Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Equivalent data size'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Equivalent data size'), findsOneWidget);
    },
  );

  testWidgets(
    'Box shadow, summarizer, color balance, phaser, and speed screens render',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: BoxShadowScreen()));
      expect(find.text('CSS Box Shadow Generator'), findsAtLeastNWidgets(1));
      expect(find.textContaining('Horizontal offset:'), findsOneWidget);
      expect(find.textContaining('Blur radius:'), findsOneWidget);
      expect(find.text('Shadow color'), findsOneWidget);
      expect(find.text('Inset shadow'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('CSS box-shadow'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('CSS box-shadow'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TextSummarizerScreen()));
      expect(find.text('Text Summarizer'), findsAtLeastNWidgets(1));
      expect(find.text('Source text'), findsOneWidget);
      expect(find.textContaining('Max sentences:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Summary'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Summary'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageColorBalanceScreen()),
      );
      expect(find.text('Image Color Balance'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Red:'), findsOneWidget);
      expect(find.textContaining('Green:'), findsOneWidget);
      expect(find.textContaining('Blue:'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Color Balance'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Color Balance'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavPhaserScreen()));
      expect(find.text('WAV Phaser'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.textContaining('Rate:'), findsOneWidget);
      expect(find.textContaining('Depth:'), findsOneWidget);
      expect(find.textContaining('Mix:'), findsOneWidget);
      expect(find.textContaining('Feedback:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Phaser'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Phaser'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: SpeedScreen()));
      expect(find.text('Speed Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Equivalent speed'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Equivalent speed'), findsOneWidget);
    },
  );

  testWidgets(
    'Sunrise, color shades, CSP, commit builder, and pressure screens render',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SunriseSunsetScreen()));
      expect(find.text('Sunrise & Sunset Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Latitude'), findsOneWidget);
      expect(find.text('Longitude'), findsOneWidget);
      expect(find.text('Timezone offset (hours)'), findsOneWidget);
      expect(find.text('Change date'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Solar times'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Solar times'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ColorShadesScreen()));
      expect(find.text('Color Shades Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Base color'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Shades and tints'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Shades and tints'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CspHeaderScreen()));
      expect(find.text('CSP Header Generator'), findsAtLeastNWidgets(1));
      expect(find.text('default-src'), findsOneWidget);
      expect(find.text('script-src'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Upgrade insecure requests'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Upgrade insecure requests'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Content-Security-Policy'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Content-Security-Policy'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Meta tag'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Meta tag'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ConventionalCommitScreen()),
      );
      expect(find.text('Conventional Commit Builder'), findsAtLeastNWidgets(1));
      expect(find.text('Commit type'), findsOneWidget);
      expect(find.text('Scope (optional)'), findsOneWidget);
      expect(find.text('Description'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Breaking change'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Breaking change'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Commit message'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Commit message'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: PressureScreen()));
      expect(find.text('Pressure Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Equivalent pressure'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Equivalent pressure'), findsOneWidget);
    },
  );

  testWidgets(
    'Secret scanner, markdown links, vibrato, Crockford, and editorconfig screens render',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: SecretScannerScreen()));
      expect(find.text('Secret Scanner'), findsAtLeastNWidgets(1));
      expect(find.text('Text to scan'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Findings'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Findings'), findsOneWidget);
      expect(find.text('AWS access key ID'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MarkdownLinksScreen()));
      expect(find.text('Markdown Link Extractor'), findsAtLeastNWidgets(1));
      expect(find.text('Markdown input'), findsOneWidget);
      expect(find.text('Unique URLs only'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Extracted links'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Extracted links'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavVibratoScreen()));
      expect(find.text('WAV Vibrato'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.textContaining('Rate:'), findsOneWidget);
      expect(find.textContaining('Depth:'), findsOneWidget);
      expect(find.textContaining('Mix:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Vibrato'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Vibrato'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CrockfordBase32Screen()));
      expect(find.text('Crockford Base32'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Result'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Result'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: EditorConfigScreen()));
      expect(find.text('EditorConfig Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Root configuration'), findsOneWidget);
      expect(find.text('Indent style'), findsOneWidget);
      expect(find.text('Indent size'), findsOneWidget);
      expect(find.text('End of line'), findsOneWidget);
      expect(find.text('Charset'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Markdown override'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Markdown override'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('EditorConfig output'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('EditorConfig output'), findsOneWidget);
    },
  );

  testWidgets(
    'Htaccess, channel extractor, tap code, energy, and auto pan screens render',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: HtaccessRedirectScreen()),
      );
      expect(
        find.text('.htaccess Redirect Generator'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Force HTTPS'), findsOneWidget);
      expect(find.text('Host canonicalization'), findsOneWidget);
      expect(find.text('Source path'), findsOneWidget);
      expect(find.text('Target URL'), findsOneWidget);
      expect(find.text('Status code'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Add redirect'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Add redirect'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('.htaccess rules'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('.htaccess rules'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageChannelExtractorScreen()),
      );
      expect(find.text('Image Channel Extractor'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Channel'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Extract Channel'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Extract Channel'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TapCodeScreen()));
      expect(find.text('Tap Code'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Result'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Result'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: EnergyScreen()));
      expect(find.text('Energy Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Equivalent energy'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Equivalent energy'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavAutoPanScreen()));
      expect(find.text('WAV Auto Pan'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.textContaining('Rate:'), findsOneWidget);
      expect(find.textContaining('Depth:'), findsOneWidget);
      expect(find.textContaining('Mix:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Auto Pan'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Auto Pan'), findsOneWidget);
    },
  );

  testWidgets(
    'Flexbox, histogram equalizer, WAV EQ, URL safety, and zodiac screens render',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: FlexboxScreen()));
      expect(find.text('CSS Flexbox Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Flex direction'), findsOneWidget);
      expect(find.text('Justify content'), findsOneWidget);
      expect(find.text('Align items'), findsOneWidget);
      expect(find.text('Flex wrap'), findsOneWidget);
      expect(find.textContaining('Gap:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Flexbox CSS'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Flexbox CSS'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageHistogramEqualizerScreen()),
      );
      expect(find.text('Image Histogram Equalizer'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Strength:'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Equalization'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Equalization'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavEqScreen()));
      expect(find.text('WAV 3-Band EQ'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.textContaining('Low:'), findsOneWidget);
      expect(find.textContaining('Mid:'), findsOneWidget);
      expect(find.textContaining('High:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply EQ'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply EQ'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: UrlSafetyScreen()));
      expect(find.text('URL Safety Analyzer'), findsAtLeastNWidgets(1));
      expect(find.text('URL'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Risk assessment'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Risk assessment'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ZodiacScreen()));
      expect(find.text('Zodiac Sign Calculator'), findsAtLeastNWidgets(1));
      expect(find.textContaining('Birth date:'), findsOneWidget);
      expect(find.text('Change date'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Zodiac sign'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Zodiac sign'), findsOneWidget);
    },
  );

  testWidgets(
    'Text shadow, subtitle shifter, IEEE 754, OKLCH, and angle screens render',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: TextShadowScreen()));
      expect(find.text('CSS Text Shadow Generator'), findsAtLeastNWidgets(1));
      expect(find.textContaining('Horizontal offset:'), findsOneWidget);
      expect(find.text('Shadow color'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Text shadow CSS'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Text shadow CSS'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: SubtitleShifterScreen()));
      expect(find.text('Subtitle Time Shifter'), findsAtLeastNWidgets(1));
      expect(find.text('Offset (seconds)'), findsOneWidget);
      expect(find.text('Subtitle input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Shifted subtitles'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Shifted subtitles'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Ieee754Screen()));
      expect(find.text('IEEE 754 Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Precision'), findsOneWidget);
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Result'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Result'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: OklchScreen()));
      expect(find.text('OKLCH Color Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Result'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Result'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: AngleScreen()));
      expect(find.text('Angle Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Equivalent angle'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Equivalent angle'), findsOneWidget);
    },
  );

  testWidgets(
    'ASCII table, image color tint, password policy, WAV ping-pong delay, and temperature converter render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: AsciiTableScreen()));
      expect(find.text('ASCII Table'), findsAtLeastNWidgets(1));
      expect(find.text('Search'), findsOneWidget);
      expect(find.text('128 character(s)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageColorTintScreen()));
      expect(find.text('Image Color Tint'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Tint color'), findsOneWidget);
      expect(find.text('Blend mode'), findsOneWidget);
      expect(find.textContaining('Strength:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Tint'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Tint'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: PasswordPolicyScreen()));
      expect(find.text('Password Policy Checker'), findsAtLeastNWidgets(1));
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Minimum length'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Policy checks'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Policy checks'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavPingPongDelayScreen()),
      );
      expect(find.text('WAV Ping-Pong Delay'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.textContaining('Delay:'), findsOneWidget);
      expect(find.textContaining('Feedback:'), findsOneWidget);
      expect(find.textContaining('Mix:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Ping-Pong Delay'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Ping-Pong Delay'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TemperatureScreen()));
      expect(find.text('Temperature Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Equivalent temperature'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Equivalent temperature'), findsOneWidget);
    },
  );

  testWidgets(
    'CSS grid, text reverser, image curves, WAV phase inverter, and paper size screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: CssGridScreen()));
      expect(find.text('CSS Grid Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Columns'), findsOneWidget);
      expect(find.text('Auto flow'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Grid CSS'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Grid CSS'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TextReverserScreen()));
      expect(find.text('Text Reverser'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Mode'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Reversed text'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Reversed text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageCurvesScreen()));
      expect(find.text('Image Curves'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Preset'), findsOneWidget);
      expect(find.text('Control points'), findsOneWidget);
      expect(find.text('Channel'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Curves'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Curves'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavPhaseInverterScreen()),
      );
      expect(find.text('WAV Phase Inverter'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Invert left channel'), findsOneWidget);
      expect(find.text('Invert right channel'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Phase Inverter'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Phase Inverter'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: PaperSizeScreen()));
      expect(find.text('Paper Size Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Paper size'), findsOneWidget);
      expect(find.text('Orientation'), findsOneWidget);
      expect(find.text('DPI'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Paper dimensions'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Paper dimensions'), findsOneWidget);
    },
  );

  testWidgets(
    'CSS filter, SRI hash, image median filter, WAV balance, and time converter screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: CssFilterScreen()));
      expect(find.text('CSS Filter Generator'), findsAtLeastNWidgets(1));
      expect(find.textContaining('Blur:'), findsOneWidget);
      expect(find.textContaining('Brightness:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Filter CSS'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Filter CSS'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: SriHashScreen()));
      expect(find.text('SRI Hash Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Content input'), findsOneWidget);
      expect(find.text('Pick file'), findsOneWidget);
      expect(find.text('Algorithm'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Integrity hashes'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Integrity hashes'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageMedianFilterScreen()),
      );
      expect(find.text('Image Median Filter'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Radius:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Median Filter'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Median Filter'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavBalanceScreen()));
      expect(find.text('WAV Stereo Balance'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.textContaining('Balance:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Balance'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Balance'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TimeScreen()));
      expect(find.text('Time Unit Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Equivalent duration'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Equivalent duration'), findsOneWidget);
    },
  );

  testWidgets(
    'Sitemap, Base36, image Gaussian blur, WAV sweep, and recovery code screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SitemapGeneratorScreen()),
      );
      expect(find.text('Sitemap Generator'), findsAtLeastNWidgets(1));
      expect(find.text('URL entries'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Sitemap XML'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Sitemap XML'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Base36Screen()));
      expect(find.text('Base36 Encoder/Decoder'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Base36 output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageGaussianBlurScreen()),
      );
      expect(find.text('Image Gaussian Blur'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Radius:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Gaussian Blur'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Gaussian Blur'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavSweepScreen()));
      expect(find.text('WAV Frequency Sweep'), findsAtLeastNWidgets(1));
      expect(find.text('Start frequency (Hz)'), findsOneWidget);
      expect(find.text('End frequency (Hz)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Generate Sweep'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Generate Sweep'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: RecoveryCodesScreen()));
      expect(find.text('Recovery Code Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Count'), findsOneWidget);
      expect(find.text('Generate Codes'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Recovery codes'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Recovery codes'), findsOneWidget);
    },
  );

  testWidgets(
    'CSS keyframes, smart quotes, image solarize, WAV reverse reverb, and flow rate screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: CssKeyframesScreen()));
      expect(find.text('CSS Keyframes Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Preset'), findsOneWidget);
      expect(find.text('Animation name'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Keyframes CSS'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Keyframes CSS'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: SmartQuotesScreen()));
      expect(find.text('Smart Quotes Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Mode'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Converted text'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Converted text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageSolarizeScreen()));
      expect(find.text('Image Solarize'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Threshold:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Solarize'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Solarize'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavReverseReverbScreen()),
      );
      expect(find.text('WAV Reverse Reverb'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.textContaining('Room size:'), findsOneWidget);
      expect(find.textContaining('Mix:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Reverse Reverb'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Reverse Reverb'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: FlowRateScreen()));
      expect(find.text('Flow Rate Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Equivalent flow rate'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Equivalent flow rate'), findsOneWidget);
    },
  );

  testWidgets(
    'Security headers, text repeater, color quantizer, WAV stereo analyzer, and density screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: SecurityHeadersScreen()));
      expect(find.text('Security Headers Generator'), findsAtLeastNWidgets(1));
      expect(find.text('HSTS max age'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Security headers'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Security headers'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TextRepeaterScreen()));
      expect(find.text('Text Repeater'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Count'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Repeated text'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Repeated text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageColorQuantizerScreen()),
      );
      expect(find.text('Image Color Quantizer'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Colors'), findsOneWidget);
      expect(find.text('Dithering'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Quantization'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Quantization'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavStereoAnalyzerScreen()),
      );
      expect(find.text('WAV Stereo Analyzer'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Stereo analysis'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Stereo analysis'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: DensityScreen()));
      expect(find.text('Density Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Equivalent density'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Equivalent density'), findsOneWidget);
    },
  );

  testWidgets(
    'Docker run, countdown, CORS, channel swap, and random picker screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: DockerRunScreen()));
      expect(find.text('Docker Run Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Image'), findsOneWidget);
      expect(find.text('Container name'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Docker command'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Docker command'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CountdownScreen()));
      expect(find.text('Countdown Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Target date/time'), findsOneWidget);
      expect(find.text('Reference date/time'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Countdown'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Countdown'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: CorsHeaderGeneratorScreen()),
      );
      expect(find.text('CORS Header Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Allowed origin'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Allowed methods'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Allowed methods'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('CORS headers'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('CORS headers'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageChannelSwapScreen()),
      );
      expect(find.text('Image Channel Swap'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Channel order'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Channel Swap'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Channel Swap'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: RandomPickerScreen()));
      expect(find.text('Random Picker'), findsAtLeastNWidgets(1));
      expect(find.text('Items (one per line)'), findsOneWidget);
      expect(find.text('Pick count'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Picked items'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Picked items'), findsOneWidget);
    },
  );

  testWidgets(
    'Nginx config, text aligner, circle crop, WAV dither, and calendar screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: NginxConfigScreen()));
      expect(find.text('Nginx Config Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Server name'), findsOneWidget);
      expect(find.text('Upstream host'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Nginx config'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Nginx config'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TextAlignScreen()));
      expect(find.text('Text Aligner'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Alignment'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Aligned text'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Aligned text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageCircleCropScreen()));
      expect(find.text('Image Circle Crop'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Circle Crop'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Circle Crop'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavDitherScreen()));
      expect(find.text('WAV Dither'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.textContaining('Amount:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Dither'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Dither'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CalendarScreen()));
      expect(find.text('Calendar Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Year'), findsOneWidget);
      expect(find.text('Month'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Calendar'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Calendar'), findsOneWidget);
    },
  );

  testWidgets(
    'Gitattributes, line numberer, image reflection, WAV spectrum, and ISO duration screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: GitattributesScreen()));
      expect(find.text('Gitattributes Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Line endings'), findsOneWidget);
      expect(find.text('Normalize text files'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Gitattributes file'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Gitattributes file'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: TextLineNumbererScreen()),
      );
      expect(find.text('Text Line Numberer'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Start number'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Numbered text'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Numbered text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageReflectionScreen()));
      expect(find.text('Image Reflection'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Reflection'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Reflection'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavSpectrumAnalyzerScreen()),
      );
      expect(find.text('WAV Spectrum Analyzer'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Spectrum analysis'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Spectrum analysis'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: IsoDurationScreen()));
      expect(find.text('ISO 8601 Duration Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Conversion mode'), findsOneWidget);
      expect(find.text('ISO 8601 duration'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Converted duration'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Converted duration'), findsOneWidget);
    },
  );

  testWidgets(
    'Systemd service, Unicode text styler, drop shadow, WAV silence, and OpenSSL command screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: SystemdServiceScreen()));
      expect(find.text('Systemd Service Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Service name'), findsOneWidget);
      expect(find.text('Description'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Systemd unit file'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Systemd unit file'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: UnicodeTextStylerScreen()),
      );
      expect(find.text('Unicode Text Styler'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Style'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Styled text'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Styled text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageDropShadowScreen()));
      expect(find.text('Image Drop Shadow'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Drop Shadow'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Drop Shadow'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavSilenceInserterScreen()),
      );
      expect(find.text('WAV Silence Inserter'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Insert Silence'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Insert Silence'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: OpensslCommandScreen()));
      expect(find.text('OpenSSL Command Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Common name'), findsOneWidget);
      expect(find.text('Key type'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('OpenSSL command'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('OpenSSL command'), findsOneWidget);
    },
  );

  testWidgets(
    'SSH config, text truncator, color splash, WAV envelope, and recurring dates screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: SshConfigScreen()));
      expect(find.text('SSH Config Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Host alias'), findsOneWidget);
      expect(find.text('Host name'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('SSH config'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('SSH config'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TextTruncatorScreen()));
      expect(find.text('Text Truncator'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Max length'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Truncated text'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Truncated text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageColorSplashScreen()),
      );
      expect(find.text('Image Color Splash'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Color Splash'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Color Splash'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavEnvelopeShaperScreen()),
      );
      expect(find.text('WAV Envelope Shaper'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.textContaining('Sustain level:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Envelope'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Envelope'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: RecurringDateScreen()));
      expect(find.text('Recurring Date Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Start date'), findsOneWidget);
      expect(find.text('Interval unit'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Dates'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Dates'), findsOneWidget);
    },
  );

  testWidgets(
    'Dockerignore, number extractor, motion blur, WAV dynamics, and security.txt screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: DockerignoreScreen()));
      expect(find.text('Dockerignore Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Git files'), findsOneWidget);
      expect(find.text('Node.js dependencies'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Dockerignore file'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Dockerignore file'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: NumberExtractorScreen()));
      expect(find.text('Number Extractor'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Sort order'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Extracted numbers'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Extracted numbers'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageMotionBlurScreen()));
      expect(find.text('Image Motion Blur'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Motion Blur'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Motion Blur'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavDynamicsAnalyzerScreen()),
      );
      expect(find.text('WAV Dynamics Analyzer'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Dynamics analysis'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Dynamics analysis'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: SecurityTxtScreen()));
      expect(find.text('Security.txt Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Contact'), findsOneWidget);
      expect(find.text('Expires'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Security.txt file'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Security.txt file'), findsOneWidget);
    },
  );

  testWidgets(
    'Dockerfile, text similarity, chroma key, silence finder, and badge screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: DockerfileScreen()));
      expect(find.text('Dockerfile Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Base image'), findsOneWidget);
      expect(find.text('Working directory'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Dockerfile'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Dockerfile'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TextSimilarityScreen()));
      expect(find.text('Text Similarity Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('First text'), findsOneWidget);
      expect(find.text('Second text'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Similarity result'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Similarity result'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageChromaKeyScreen()));
      expect(find.text('Image Chroma Key'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Chroma Key'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Chroma Key'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavSilenceFinderScreen()),
      );
      expect(find.text('WAV Silence Finder'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Silent regions'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Silent regions'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: GithubBadgeScreen()));
      expect(find.text('GitHub Badge Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Label'), findsOneWidget);
      expect(find.text('Message'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Badge'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Badge'), findsOneWidget);
    },
  );

  testWidgets(
    'Docker Compose, character frequency, spotlight blur, WAV crossfader, and timecode screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: DockerComposeScreen()));
      expect(find.text('Docker Compose Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Service name'), findsOneWidget);
      expect(find.text('Image'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Docker Compose file'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Docker Compose file'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: CharacterFrequencyScreen()),
      );
      expect(
        find.text('Character Frequency Analyzer'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Ignore case'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Character frequencies'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Character frequencies'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageSpotlightBlurScreen()),
      );
      expect(find.text('Image Spotlight Blur'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Spotlight Blur'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Spotlight Blur'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavCrossfaderScreen()));
      expect(find.text('WAV Crossfader'), findsAtLeastNWidgets(1));
      expect(find.text('Pick first WAV'), findsOneWidget);
      expect(find.text('Pick second WAV'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Crossfade WAVs'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Crossfade WAVs'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TimecodeScreen()));
      expect(find.text('Timecode Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Frame rate'), findsOneWidget);
      expect(find.text('Conversion mode'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Converted timecode'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Converted timecode'), findsOneWidget);
    },
  );

  testWidgets(
    'Makefile, whitespace visualizer, aspect pad, WAV pitch shifter, and XOR cipher screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: MakefileScreen()));
      expect(find.text('Makefile Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Install command'), findsOneWidget);
      expect(find.text('Build command'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Makefile'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Makefile'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WhitespaceVisualizerScreen()),
      );
      expect(find.text('Whitespace Visualizer'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Show spaces'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Visualized text'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Visualized text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageAspectPadScreen()));
      expect(find.text('Image Aspect Pad'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Aspect ratio'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Aspect Pad'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Aspect Pad'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavPitchShifterScreen()));
      expect(find.text('WAV Pitch Shifter'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.textContaining('Pitch shift:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Shift Pitch'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Shift Pitch'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: XorCipherScreen()));
      expect(find.text('XOR Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Key'), findsOneWidget);
      expect(find.text('Conversion mode'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('XOR result'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('XOR result'), findsOneWidget);
    },
  );

  testWidgets(
    'Git config, Markdown escaper, pixel sort, WAV time stretcher, and fraction converter screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: GitConfigScreen()));
      expect(find.text('Git Config Generator'), findsAtLeastNWidgets(1));
      expect(find.text('User name'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('.gitconfig'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('.gitconfig'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MarkdownEscaperScreen()));
      expect(find.text('Markdown Escaper'), findsAtLeastNWidgets(1));
      expect(find.text('Conversion mode'), findsOneWidget);
      expect(find.text('Markdown text'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Markdown result'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Markdown result'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImagePixelSortScreen()));
      expect(find.text('Image Pixel Sort'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Direction'), findsOneWidget);
      expect(find.text('Sort by'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Pixel Sort'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Pixel Sort'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavTimeStretcherScreen()),
      );
      expect(find.text('WAV Time Stretcher'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Stretch factor'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Stretch Audio'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Stretch Audio'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: FractionConverterScreen()),
      );
      expect(find.text('Fraction Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Decimal'), findsOneWidget);
      expect(find.text('Max denominator'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Converted fraction'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Converted fraction'), findsOneWidget);
    },
  );

  testWidgets(
    'Database URI, line range, tilt-shift, WAV spectrogram, and percentage screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: DatabaseConnectionUriScreen()),
      );
      expect(
        find.text('Database Connection URI Builder'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Engine'), findsOneWidget);
      expect(find.text('Host'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Connection URI'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Connection URI'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: LineRangeExtractorScreen()),
      );
      expect(find.text('Line Range Extractor'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Extracted lines'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Extracted lines'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageTiltShiftScreen()));
      expect(find.text('Image Tilt-Shift'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Focus position:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Tilt-Shift'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Tilt-Shift'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavSpectrogramScreen()));
      expect(find.text('WAV Spectrogram'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('FFT size'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Generate Spectrogram'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Generate Spectrogram'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: PercentageCalculatorScreen()),
      );
      expect(find.text('Percentage Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Calculation'), findsOneWidget);
      expect(find.text('Percent (%)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Percentage result'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Percentage result'), findsOneWidget);
    },
  );

  testWidgets(
    'Git hook, filename sanitizer, pencil sketch, WAV tempo, and comment stripper screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: GitHookScreen()));
      expect(find.text('Git Hook Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Hook type'), findsOneWidget);
      expect(find.text('Commands'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hook script'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Hook script'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: FilenameSanitizerScreen()),
      );
      expect(find.text('Filename Sanitizer'), findsAtLeastNWidgets(1));
      expect(find.text('Filename or path'), findsOneWidget);
      expect(find.text('Max length'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Sanitized filename'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Sanitized filename'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImagePencilSketchScreen()),
      );
      expect(find.text('Image Pencil Sketch'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Sketch strength:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Pencil Sketch'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Pencil Sketch'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavTempoDetectorScreen()),
      );
      expect(find.text('WAV Tempo Detector'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Detect Tempo'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Detect Tempo'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CommentStripperScreen()));
      expect(find.text('Comment Stripper'), findsAtLeastNWidgets(1));
      expect(find.text('Syntax'), findsOneWidget);
      expect(find.text('Source text'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Stripped text'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Stripped text'), findsOneWidget);
    },
  );

  testWidgets(
    'Systemd timer, unified diff, CRT effect, WAV key, and palette contrast screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: SystemdTimerScreen()));
      expect(find.text('Systemd Timer Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Timer name'), findsOneWidget);
      expect(find.text('OnCalendar'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Timer unit'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Timer unit'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: UnifiedDiffScreen()));
      expect(find.text('Unified Diff Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Old text'), findsOneWidget);
      expect(find.text('New text'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Unified diff'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Unified diff'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageCrtEffectScreen()));
      expect(find.text('Image CRT Effect'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Scanline spacing:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply CRT Effect'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply CRT Effect'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavKeyDetectorScreen()));
      expect(find.text('WAV Key Detector'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Detect Key'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Detect Key'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: PaletteContrastScreen()));
      expect(find.text('Palette Contrast Auditor'), findsAtLeastNWidgets(1));
      expect(find.text('Palette colors'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Contrast pairs'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Contrast pairs'), findsOneWidget);
    },
  );

  testWidgets(
    'Kubernetes manifest, template renderer, comic filter, UUencode, and license screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: KubernetesManifestScreen()),
      );
      expect(
        find.text('Kubernetes Manifest Generator'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Name'), findsOneWidget);
      expect(find.text('Image'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Manifest'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Manifest'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: TemplateRendererScreen()),
      );
      expect(find.text('Template Renderer'), findsAtLeastNWidgets(1));
      expect(find.text('Template'), findsOneWidget);
      expect(find.text('Variables'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Rendered output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Rendered output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageComicFilterScreen()),
      );
      expect(find.text('Image Comic Filter'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Color levels:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Comic Filter'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Comic Filter'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: UuencodeScreen()));
      expect(find.text('UUencode / Uudecode'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Filename'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('UUencoded text'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('UUencoded text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: LicenseGeneratorScreen()),
      );
      expect(find.text('License Generator'), findsAtLeastNWidgets(1));
      expect(find.text('License'), findsOneWidget);
      expect(find.text('Copyright holder'), findsOneWidget);
      expect(find.text('Year'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('License text'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('License text'), findsOneWidget);
    },
  );

  testWidgets(
    'Commit validator, line length, pixel art, JSON redactor, and metronome screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: CommitValidatorScreen()));
      expect(
        find.text('Conventional Commit Validator'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Commit message'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Validation result'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Validation result'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: LineLengthScreen()));
      expect(find.text('Line Length Checker'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Max line length'), findsOneWidget);
      expect(find.text('Tab width'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Long lines'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Long lines'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImagePixelArtScreen()));
      expect(find.text('Image Pixel Art'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.textContaining('Block size:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Pixel Art'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Pixel Art'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: JsonRedactorScreen()));
      expect(find.text('JSON Secret Redactor'), findsAtLeastNWidgets(1));
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Redacted JSON'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Redacted JSON'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavMetronomeScreen()));
      expect(find.text('WAV Metronome Generator'), findsAtLeastNWidgets(1));
      expect(find.text('BPM'), findsOneWidget);
      expect(find.text('Beats per bar'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Generate Metronome'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Generate Metronome'), findsOneWidget);
    },
  );

  testWidgets(
    'SQL select, sentence splitter, click remover, number formatter, and affine cipher screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: SqlSelectScreen()));
      expect(find.text('SQL SELECT Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Table'), findsOneWidget);
      expect(find.text('Columns'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('SQL query'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('SQL query'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: SentenceSplitterScreen()),
      );
      expect(find.text('Sentence Splitter'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Sentences'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Sentences'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavClickRemoverScreen()));
      expect(find.text('WAV Click Remover'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.textContaining('Click threshold:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Remove Clicks'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Remove Clicks'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: NumberFormatterScreen()));
      expect(find.text('Number Formatter'), findsAtLeastNWidgets(1));
      expect(find.text('Number'), findsOneWidget);
      expect(find.text('Thousands separator'), findsOneWidget);
      expect(find.text('Decimal separator'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Formatted number'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Formatted number'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: AffineCipherScreen()));
      expect(find.text('Affine Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Multiplier (a)'), findsOneWidget);
      expect(find.text('Shift (b)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Cipher result'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Cipher result'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ChangelogGeneratorScreen()),
      );
      expect(find.text('Changelog Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Changelog title'), findsOneWidget);
      expect(find.text('Version'), findsOneWidget);
      expect(find.text('Release date'), findsOneWidget);
      expect(find.text('Commits'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('commit(s)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('commit(s)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: DuplicateWordFinderScreen()),
      );
      expect(find.text('Duplicate Word Finder'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Ignore case'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Duplicate words'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Duplicate words'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageKaleidoscopeScreen()),
      );
      expect(find.text('Image Kaleidoscope'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Segments: 6'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Kaleidoscope'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Kaleidoscope'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WordsToNumberScreen()));
      expect(find.text('Words to Number Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Number words'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Number'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('2026'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: BaudotScreen()));
      expect(find.text('Baudot Codec'), findsAtLeastNWidgets(1));
      expect(find.text('Encode'), findsOneWidget);
      expect(find.text('Decode'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Baudot binary'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Baudot binary'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: BifidScreen()));
      expect(find.text('Bifid Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Encode'), findsOneWidget);
      expect(find.text('Decode'), findsOneWidget);
      expect(find.text('Keyword (optional)'), findsOneWidget);
      expect(find.text('Period'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Bifid output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Bifid output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageFisheyeScreen()));
      expect(find.text('Image Fisheye'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Strength: 0.50'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Fisheye'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Fisheye'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: LeetSpeakScreen()));
      expect(find.text('Leet Speak Translator'), findsAtLeastNWidgets(1));
      expect(find.text('Encode'), findsOneWidget);
      expect(find.text('Decode'), findsOneWidget);
      expect(find.text('Intensity'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Leet output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Leet output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: PackageJsonGeneratorScreen()),
      );
      expect(find.text('package.json Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Package name'), findsOneWidget);
      expect(find.text('Version'), findsOneWidget);
      expect(find.text('Description'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('package.json'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('package.json'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavDeEsserScreen()));
      expect(find.text('WAV De-esser'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.textContaining('Threshold:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply De-esser'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply De-esser'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ExcelColumnScreen()));
      expect(find.text('Excel Column Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Column label or number'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Excel column result'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('16384'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: TsconfigGeneratorScreen()),
      );
      expect(find.text('tsconfig.json Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Target'), findsOneWidget);
      expect(find.text('Module'), findsOneWidget);
      expect(find.text('Module resolution'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('tsconfig.json'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('tsconfig.json'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageWaveDistortionScreen()),
      );
      expect(find.text('Image Wave Distortion'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Amplitude: 12 px'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Wave'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Wave'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ZalgoTextScreen()));
      expect(find.text('Zalgo Text Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Seed'), findsOneWidget);
      expect(find.text('Above'), findsOneWidget);
      expect(find.text('Below'), findsOneWidget);
      expect(find.text('Middle'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Zalgo text'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Zalgo text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavNotchFilterScreen()));
      expect(find.text('WAV Notch Filter'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Frequency (Hz)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Notch'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Notch'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageGlitchScreen()));
      expect(find.text('Image Glitch Effect'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Slices: 12'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Glitch'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Glitch'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: MermaidFlowchartScreen()),
      );
      expect(find.text('Mermaid Flowchart Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Direction'), findsOneWidget);
      expect(find.text('Connections'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Mermaid flowchart'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Mermaid flowchart'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: AnagramFinderScreen()));
      expect(find.text('Anagram Finder'), findsAtLeastNWidgets(1));
      expect(find.text('Words'), findsOneWidget);
      expect(find.text('Minimum length'), findsOneWidget);
      expect(find.text('Ignore case'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Anagram groups'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Anagram groups'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: CssColorExtractorScreen()),
      );
      expect(find.text('CSS Color Extractor'), findsAtLeastNWidgets(1));
      expect(find.text('CSS / HTML input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Extracted colors'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Extracted colors'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WavStutterScreen()));
      expect(find.text('WAV Stutter'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV'), findsOneWidget);
      expect(find.text('Slice length: 100 ms'), findsOneWidget);
      expect(find.text('Repeats per slice: 2'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Stutter'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Stutter'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: IcsEventScreen()));
      expect(find.text('ICS Event Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Event title'), findsOneWidget);
      expect(find.text('Start (YYYY-MM-DDTHH:MM)'), findsOneWidget);
      expect(find.text('End (YYYY-MM-DDTHH:MM)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('ICS output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('ICS output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: KubernetesSecretScreen()),
      );
      expect(find.text('Kubernetes Secret Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Secret name'), findsOneWidget);
      expect(find.text('Secret type'), findsOneWidget);
      expect(find.text('Data (KEY=value)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Secret YAML'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Secret YAML'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TextShuffleScreen()));
      expect(find.text('Text Shuffler'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Seed'), findsOneWidget);
      expect(find.text('Remove empty lines'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Shuffled text'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Shuffled text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MorseAudioScreen()));
      expect(find.text('Morse Audio Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Text'), findsOneWidget);
      expect(find.text('WPM: 20'), findsOneWidget);
      expect(find.text('Tone frequency: 700 Hz'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Generate Morse WAV'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Generate Morse WAV'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageGridOverlayScreen()),
      );
      expect(find.text('Image Grid Overlay'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Spacing: 64 px'), findsOneWidget);
      expect(find.text('Thickness: 1 px'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Grid'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Grid'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: EnigmaScreen()));
      expect(find.text('Enigma Machine'), findsAtLeastNWidgets(1));
      expect(find.text('Rotors'), findsOneWidget);
      expect(find.text('Reflector'), findsOneWidget);
      expect(find.text('Rotor positions'), findsOneWidget);
      expect(find.text('Ring settings'), findsOneWidget);
      expect(find.text('Plugboard'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Enigma output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Enigma output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: IbanScreen()));
      expect(find.text('IBAN Validator'), findsAtLeastNWidgets(1));
      expect(find.text('IBAN'), findsOneWidget);
      expect(find.text('IBAN validation'), findsOneWidget);
      expect(find.text('Valid IBAN'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: VCardGeneratorScreen()));
      expect(find.text('vCard Generator'), findsAtLeastNWidgets(1));
      expect(find.text('First name'), findsOneWidget);
      expect(find.text('Last name'), findsOneWidget);
      expect(find.text('Organization'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('vCard output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('vCard output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: SqlCreateTableScreen()));
      expect(find.text('SQL CREATE TABLE Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Table name'), findsOneWidget);
      expect(find.text('JSON sample'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('SQL DDL'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('SQL DDL'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: OtpAuthUriScreen()));
      expect(find.text('OTP Auth URI Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Issuer'), findsOneWidget);
      expect(find.text('Account'), findsOneWidget);
      expect(find.text('Base32 secret'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('otpauth URI'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('otpauth URI'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CardValidatorScreen()));
      expect(find.text('Payment Card Validator'), findsAtLeastNWidgets(1));
      expect(find.text('Card number'), findsOneWidget);
      expect(find.text('Card validation'), findsOneWidget);
      expect(find.text('Valid card'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: JsonToGoScreen()));
      expect(find.text('JSON to Go Struct'), findsAtLeastNWidgets(1));
      expect(find.text('Root type name'), findsOneWidget);
      expect(find.text('Package name'), findsOneWidget);
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Go structs'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Go structs'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CsvToXmlScreen()));
      expect(find.text('CSV to XML Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Delimiter'), findsOneWidget);
      expect(find.text('Root element'), findsOneWidget);
      expect(find.text('Row element'), findsOneWidget);
      expect(find.text('CSV input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('XML output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('XML output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ColorBlindPaletteScreen()),
      );
      expect(
        find.text('Color Blindness Palette Simulator'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Palette colors'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Color blindness simulation'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Color blindness simulation'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: IcsParserScreen()));
      expect(find.text('ICS Event Parser'), findsAtLeastNWidgets(1));
      expect(find.text('ICS input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Parsed events'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Parsed events'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Mp3CueSplitterScreen()));
      expect(find.text('MP3 CUE Splitter'), findsAtLeastNWidgets(1));
      expect(find.text('Pick MP3'), findsOneWidget);
      expect(find.text('CUE sheet'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Split by CUE'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Split by CUE'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: RomanCalculatorScreen()));
      expect(find.text('Roman Numeral Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Roman expression'), findsOneWidget);
      expect(find.text('Result'), findsOneWidget);
      expect(find.text('XXIII'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageTilerScreen()));
      expect(find.text('Image Tiler'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Columns: 2'), findsOneWidget);
      expect(find.text('Rows: 2'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Tile'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Tile'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: OpenApiEndpointsScreen()),
      );
      expect(find.text('OpenAPI Endpoint Extractor'), findsAtLeastNWidgets(1));
      expect(find.text('OpenAPI JSON'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Extracted endpoints'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Extracted endpoints'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: HtmlTableJsonScreen()));
      expect(find.text('HTML Table ↔ JSON'), findsAtLeastNWidgets(1));
      expect(find.text('HTML to JSON'), findsOneWidget);
      expect(find.text('JSON to HTML'), findsOneWidget);
      expect(find.text('HTML input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('JSON output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('JSON output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: AdfgxScreen()));
      expect(find.text('ADFGX Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Transposition key'), findsOneWidget);
      expect(find.text('Square keyword'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('ADFGX output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('ADFGX output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: DockerfileLinterScreen()),
      );
      expect(find.text('Dockerfile Linter'), findsAtLeastNWidgets(1));
      expect(find.text('Dockerfile'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Lint findings'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Lint findings'), findsOneWidget);
      expect(find.text('No issues found.'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ZeroWidthStegoScreen()));
      expect(find.text('Zero-Width Steganography'), findsAtLeastNWidgets(1));
      expect(find.text('Cover text'), findsOneWidget);
      expect(find.text('Secret message'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Stego text'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Stego text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: BiorhythmScreen()));
      expect(find.text('Biorhythm Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Birth date'), findsOneWidget);
      expect(find.text('Target date'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Biorhythm'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Biorhythm'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ChineseNumeralConverterScreen()),
      );
      expect(find.text('Chinese Numeral Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Number'), findsOneWidget);
      expect(find.text('Financial numerals'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Chinese numeral'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Chinese numeral'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TrifidCipherScreen()));
      expect(find.text('Trifid Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Keyword'), findsOneWidget);
      expect(find.text('Period'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Trifid output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Trifid output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: HijriDateConverterScreen()),
      );
      expect(find.text('Hijri Date Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Gregorian date'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hijri date'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Hijri date'), findsOneWidget);
      expect(find.text('1420-09-24'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: DecibelConverterScreen()),
      );
      expect(find.text('Decibel Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Conversion'), findsOneWidget);
      expect(find.text('To dB'), findsOneWidget);
      expect(find.text('Ratio'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Result'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Result'), findsOneWidget);
      expect(find.text('10'), findsNWidgets(2));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: MacAddressToolkitScreen()),
      );
      expect(find.text('MAC Address Toolkit'), findsAtLeastNWidgets(1));
      expect(find.text('MAC address'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('MAC address details'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('MAC address details'), findsOneWidget);
      expect(find.text('EUI-64'), findsOneWidget);
      expect(find.text('fe80::21a:2bff:fe3c:4d5e'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: SubtitleMergerScreen()));
      expect(find.text('Subtitle Merger'), findsAtLeastNWidgets(1));
      expect(find.text('First subtitle'), findsOneWidget);
      expect(find.text('Second subtitle'), findsOneWidget);
      expect(find.text('Second offset (seconds)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Merged subtitles'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Merged subtitles'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: HammingCodecScreen()));
      expect(find.text('Hamming Codec'), findsAtLeastNWidgets(1));
      expect(find.text('Data bits'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hamming codeword'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Hamming codeword'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: DataEntropyAnalyzerScreen()),
      );
      expect(find.text('Data Entropy Analyzer'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Chunk size'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Entropy analysis'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Entropy analysis'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Chunk analysis'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Chunk analysis'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MayaCalendarScreen()));
      expect(find.text('Maya Calendar Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Gregorian date'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Maya date'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Maya date'), findsOneWidget);
      expect(find.text('13.0.0.0.0'), findsOneWidget);
      expect(find.text('Tzolkin: 4 Ajaw'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: TireSizeCalculatorScreen()),
      );
      expect(find.text('Tire Size Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Original tire size'), findsOneWidget);
      expect(find.text('Alternative tire size'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Tire dimensions'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Tire dimensions'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Size comparison'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Size comparison'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TextBannerScreen()));
      expect(find.text('Text Banner Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Banner text'), findsOneWidget);
      expect(find.text('Scale'), findsOneWidget);
      expect(find.text('Fill character'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Text banner'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Text banner'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ShellScriptLinterScreen()),
      );
      expect(find.text('Shell Script Linter'), findsAtLeastNWidgets(1));
      expect(find.text('Shell script'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Lint findings'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Lint findings'), findsOneWidget);
      expect(find.text('No issues found.'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: UnifiedDiffApplierScreen()),
      );
      expect(find.text('Unified Diff Applier'), findsAtLeastNWidgets(1));
      expect(find.text('Original text'), findsOneWidget);
      expect(find.text('Unified diff'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Patched text'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Patched text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: SingleByteXorCrackerScreen()),
      );
      expect(find.text('Single-Byte XOR Cracker'), findsAtLeastNWidgets(1));
      expect(find.text('Hex ciphertext'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Crack results'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Crack results'), findsOneWidget);
      expect(find.textContaining('Key 0x2A'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: AwgWireGaugeScreen()));
      expect(find.text('AWG Wire Gauge Converter'), findsAtLeastNWidgets(1));
      expect(find.text('AWG size'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Wire gauge details'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Wire gauge details'), findsOneWidget);
      expect(find.text('12'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: JapaneseEraConverterScreen()),
      );
      expect(find.text('Japanese Era Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Gregorian date'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Japanese era date'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Japanese era date'), findsOneWidget);
      expect(find.text('Reiwa 元 (令和元年)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: MagicBytesIdentifierScreen()),
      );
      expect(find.text('Magic Bytes Identifier'), findsAtLeastNWidgets(1));
      expect(find.text('Hex bytes'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Detected file type'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Detected file type'), findsOneWidget);
      expect(find.text('PNG image (.png)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: NihilistCipherScreen()));
      expect(find.text('Nihilist Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Polybius keyword'), findsOneWidget);
      expect(find.text('Additive key'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Nihilist output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Nihilist output'), findsOneWidget);
      expect(find.text('48 30 85 56 49'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ScreenSizeCalculatorScreen()),
      );
      expect(find.text('Screen Size Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Diagonal (inches)'), findsOneWidget);
      expect(find.text('Aspect width'), findsOneWidget);
      expect(find.text('Resolution height'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Screen dimensions'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Screen dimensions'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CsvValidatorScreen()));
      expect(find.text('CSV Validator'), findsAtLeastNWidgets(1));
      expect(find.text('CSV input'), findsOneWidget);
      expect(find.text('Delimiter'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Validation report'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Validation report'), findsOneWidget);
      expect(find.text('Valid CSV'), findsOneWidget);
      expect(find.text('No issues found.'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: JsonToRustStructScreen()),
      );
      expect(find.text('JSON to Rust Struct'), findsAtLeastNWidgets(1));
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Rust structs'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Rust structs'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: HashIdentifierScreen()));
      expect(find.text('Hash Identifier'), findsAtLeastNWidgets(1));
      expect(find.text('Hash or hash string'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Possible hash types'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Possible hash types'), findsOneWidget);
      expect(find.text('MD5 (128-bit)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Base58CheckScreen()));
      expect(find.text('Base58Check Encoder/Decoder'), findsAtLeastNWidgets(1));
      expect(find.text('Version (hex)'), findsOneWidget);
      expect(find.text('Payload hex'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Base58Check output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Base58Check output'), findsOneWidget);
      expect(find.text('1A1zP1eP5QGefi2DMPTfTL5SLmv7DivfNa'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: HtmlToPlainTextScreen()));
      expect(find.text('HTML to Plain Text'), findsAtLeastNWidgets(1));
      expect(find.text('HTML input'), findsOneWidget);
      expect(find.text('Include link URLs'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Plain text'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Plain text'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ShoeSizeConverterScreen()),
      );
      expect(find.text('Shoe Size Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Size system'), findsOneWidget);
      expect(find.text('EU size'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Shoe size conversion'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Shoe size conversion'), findsOneWidget);
      expect(find.textContaining('EU 42'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: JsonToPythonScreen()));
      expect(find.text('JSON to Python Dataclass'), findsAtLeastNWidgets(1));
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Python dataclasses'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Python dataclasses'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Utf16Utf32Screen()));
      expect(find.text('UTF-16/UTF-32 Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Encoding'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Encoded hex'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Encoded hex'), findsOneWidget);
      expect(find.text('Hello 😀'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: DateRangeOverlapScreen()),
      );
      expect(
        find.text('Date Range Overlap Calculator'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Range A start'), findsOneWidget);
      expect(find.text('Range B end'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Range overlap'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Range overlap'), findsOneWidget);
      expect(find.textContaining('Overlap: 2024-01-20'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: EmailHeaderAnalyzerScreen()),
      );
      expect(find.text('Email Header Analyzer'), findsAtLeastNWidgets(1));
      expect(find.text('Raw email headers'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Header summary'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Header summary'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Received hops'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Received hops'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Authentication results'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Authentication results'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Findings'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Findings'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: OpenApiMarkdownScreen()));
      expect(find.text('OpenAPI Markdown Docs'), findsAtLeastNWidgets(1));
      expect(find.text('OpenAPI JSON'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Markdown documentation'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Markdown documentation'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MarkdownLatexScreen()));
      expect(find.text('Markdown to LaTeX'), findsAtLeastNWidgets(1));
      expect(find.text('Markdown input'), findsOneWidget);
      expect(find.text('Full LaTeX document'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('LaTeX output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('LaTeX output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Bech32Screen()));
      expect(find.text('Bech32 Encoder/Decoder'), findsAtLeastNWidgets(1));
      expect(find.text('Human-readable part (HRP)'), findsOneWidget);
      expect(find.text('Variant'), findsOneWidget);
      expect(find.text('Payload hex'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Bech32 output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Bech32 output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: JsonToKotlinScreen()));
      expect(find.text('JSON to Kotlin Data Class'), findsAtLeastNWidgets(1));
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Kotlin data classes'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Kotlin data classes'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CsvMarkdownScreen()));
      expect(find.text('CSV to Markdown Table'), findsAtLeastNWidgets(1));
      expect(find.text('Delimiter'), findsOneWidget);
      expect(find.text('Alignment'), findsOneWidget);
      expect(find.text('First row is header'), findsOneWidget);
      expect(find.text('CSV input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Markdown table'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Markdown table'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: BitcoinUnitConverterScreen()),
      );
      expect(find.text('Bitcoin Unit Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Amount'), findsOneWidget);
      expect(find.text('Source unit'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Bitcoin equivalents'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Bitcoin equivalents'), findsOneWidget);
      expect(find.text('50000000'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: SpfDmarcValidatorScreen()),
      );
      expect(find.text('SPF & DMARC Validator'), findsAtLeastNWidgets(1));
      expect(find.text('SPF record'), findsOneWidget);
      expect(find.text('DMARC record'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('SPF validation'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('SPF validation'), findsOneWidget);
      expect(find.text('Valid SPF record'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('DMARC validation'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('DMARC validation'), findsOneWidget);
      expect(find.text('Valid DMARC record'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: HebrewDateConverterScreen()),
      );
      expect(find.text('Hebrew Date Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Gregorian date'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hebrew date'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Hebrew date'), findsOneWidget);
      expect(find.text('15 Nisan 5784'), findsOneWidget);
      expect(find.text('Hebrew leap year (13 months)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: BencodeScreen()));
      expect(find.text('Bencode Encoder/Decoder'), findsAtLeastNWidgets(1));
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Bencode output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Bencode output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: OpenApiCurlScreen()));
      expect(find.text('OpenAPI to cURL'), findsAtLeastNWidgets(1));
      expect(find.text('Server URL override'), findsOneWidget);
      expect(find.text('OpenAPI JSON'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('cURL examples'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('cURL examples'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MarkdownBbcodeScreen()));
      expect(find.text('Markdown to BBCode'), findsAtLeastNWidgets(1));
      expect(find.text('Markdown input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('BBCode output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('BBCode output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageLsbScreen()));
      expect(find.text('Image LSB Steganography'), findsAtLeastNWidgets(1));
      expect(find.text('Pick image'), findsOneWidget);
      expect(find.text('Secret message'), findsOneWidget);
      expect(find.text('Hide Message'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: SubtitleSplitterScreen()),
      );
      expect(find.text('Subtitle Cue Splitter'), findsAtLeastNWidgets(1));
      expect(find.text('Subtitle input (SRT or VTT)'), findsOneWidget);
      expect(find.text('Max characters per cue'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Split subtitles'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Split subtitles'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: JsonToCSharpScreen()));
      expect(find.text('JSON to C# Class'), findsAtLeastNWidgets(1));
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('C# classes'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('C# classes'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: PemDerConverterScreen()));
      expect(find.text('PEM/DER Converter'), findsAtLeastNWidgets(1));
      expect(find.text('PEM input'), findsOneWidget);
      expect(find.text('DER output format'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('DER output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('DER output'), findsOneWidget);
      expect(find.text('30 03 02 01 00'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: IntelHexScreen()));
      expect(find.text('Intel HEX Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Byte values (hex)'), findsOneWidget);
      expect(find.text('Base address'), findsOneWidget);
      expect(find.text('Bytes per record'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Intel HEX output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Intel HEX output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: SiderealTimeScreen()));
      expect(find.text('Sidereal Time Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('UTC date and time'), findsOneWidget);
      expect(find.text('Longitude (degrees east)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Sidereal time'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Sidereal time'), findsOneWidget);
      expect(find.textContaining('18:41:51'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CsvYamlScreen()));
      expect(find.text('CSV to YAML Converter'), findsAtLeastNWidgets(1));
      expect(find.text('First row contains column names'), findsOneWidget);
      expect(find.text('Infer numbers, booleans, and null'), findsOneWidget);
      expect(find.text('CSV input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('YAML output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('YAML output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: SRecordScreen()));
      expect(find.text('S-Record Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Byte values (hex)'), findsOneWidget);
      expect(find.text('Base address'), findsOneWidget);
      expect(find.text('Bytes per record'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('S-Record output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('S-Record output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TlsCipherScreen()));
      expect(find.text('TLS Cipher Suite Lookup'), findsAtLeastNWidgets(1));
      expect(find.text('Cipher suite search'), findsOneWidget);
      expect(find.text('Cipher suites'), findsOneWidget);
      expect(find.textContaining('of 27 suite(s)'), findsOneWidget);
      expect(find.text('TLS_AES_128_GCM_SHA256'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: RingSizeConverterScreen()),
      );
      expect(find.text('Ring Size Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Size system'), findsOneWidget);
      expect(find.text('Ring size'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Ring size conversion'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ring size conversion'), findsOneWidget);
      expect(find.text('51.9 mm'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: EasterDateScreen()));
      expect(find.text('Easter Date Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Year'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Easter dates'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Easter dates'), findsOneWidget);
      expect(find.text('2024-03-31'), findsOneWidget);
      expect(find.text('2024-05-05'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: JsonToJavaScreen()));
      expect(find.text('JSON to Java Record'), findsAtLeastNWidgets(1));
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Java records'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Java records'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: PgpArmorScreen()));
      expect(
        find.text('PGP ASCII Armor Encoder/Decoder'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Armor type'), findsOneWidget);
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('Comment (optional)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Armor output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Armor output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: VlqCodecScreen()));
      expect(find.text('VLQ & Varint Codec'), findsAtLeastNWidgets(1));
      expect(find.text('Unsigned Varint'), findsOneWidget);
      expect(find.text('Base64 VLQ'), findsOneWidget);
      expect(
        find.text('Unsigned integers (space or comma separated)'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Encoded varint bytes'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Encoded varint bytes'), findsOneWidget);
      expect(find.text('00 7F 80 01 AC 02 80 80 01'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: JalaliDateConverterScreen()),
      );
      expect(find.text('Jalali Date Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Gregorian → Jalali'), findsOneWidget);
      expect(find.text('Jalali → Gregorian'), findsOneWidget);
      expect(find.text('Gregorian date (YYYY-MM-DD)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Jalali date'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Jalali date'), findsOneWidget);
      expect(find.text('1403-01-01'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: OvenTemperatureScreen()));
      expect(find.text('Oven Temperature Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Scale'), findsOneWidget);
      expect(find.text('Gas mark'), findsAtLeastNWidgets(1));
      await tester.scrollUntilVisible(
        find.text('Oven temperature conversion'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Oven temperature conversion'), findsOneWidget);
      expect(find.text('180°C'), findsOneWidget);
      expect(find.text('160°C fan'), findsOneWidget);
      expect(find.text('356°F'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: JsonToSqlInsertScreen()));
      expect(find.text('JSON to SQL INSERT'), findsAtLeastNWidgets(1));
      expect(find.text('Table name'), findsOneWidget);
      expect(find.text('Flatten nested objects'), findsOneWidget);
      expect(find.text('Quote identifiers'), findsOneWidget);
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('SQL INSERT statement'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('SQL INSERT statement'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: MarkdownAsciidocScreen()),
      );
      expect(find.text('Markdown to AsciiDoc'), findsAtLeastNWidgets(1));
      expect(find.text('Markdown input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('AsciiDoc output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('AsciiDoc output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CborCodecScreen()));
      expect(find.text('CBOR Encoder/Decoder'), findsAtLeastNWidgets(1));
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('CBOR hex output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('CBOR hex output'), findsOneWidget);
      expect(find.textContaining('A4'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: EthiopianDateConverterScreen()),
      );
      expect(find.text('Ethiopian Date Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Gregorian → Ethiopian'), findsOneWidget);
      expect(find.text('Ethiopian → Gregorian'), findsOneWidget);
      expect(find.text('Gregorian date (YYYY-MM-DD)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Ethiopian date'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ethiopian date'), findsOneWidget);
      expect(find.text('2016-01-01'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: FileTypeVerifierScreen()),
      );
      expect(find.text('File Type Verifier'), findsAtLeastNWidgets(1));
      expect(find.text('Filename or extension'), findsOneWidget);
      expect(find.text('Leading bytes (hex)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('File type verdict'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('File type verdict'), findsOneWidget);
      expect(
        find.textContaining('matches detected PNG image'),
        findsAtLeastNWidgets(1),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: OpenApiTypescriptScreen()),
      );
      expect(find.text('OpenAPI to TypeScript Types'), findsAtLeastNWidgets(1));
      expect(find.text('OpenAPI JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('TypeScript types'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('TypeScript types'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ConfusableDetectorScreen()),
      );
      expect(find.text('Unicode Confusable Detector'), findsAtLeastNWidgets(1));
      expect(find.text('Text or domain to inspect'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Confusable analysis'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Confusable analysis'), findsOneWidget);
      expect(find.text('High risk'), findsOneWidget);
      expect(
        find.textContaining('ASCII skeleton: paypal.com'),
        findsAtLeastNWidgets(1),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CrcCalculatorScreen()));
      expect(find.text('CRC-8 & CRC-16 Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Algorithm'), findsOneWidget);
      expect(find.text('Data to checksum'), findsOneWidget);
      expect(find.text('Input is hex bytes'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('CRC result'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('CRC result'), findsOneWidget);
      expect(find.text('0x29B1'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: PregnancyDueDateScreen()),
      );
      expect(
        find.text('Pregnancy Due Date Calculator'),
        findsAtLeastNWidgets(1),
      );
      expect(
        find.text('First day of last period (YYYY-MM-DD)'),
        findsOneWidget,
      );
      expect(find.text('Cycle length (days)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Pregnancy timeline'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Pregnancy timeline'), findsOneWidget);
      expect(find.text('Second trimester starts'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: VideoBitrateCalculatorScreen()),
      );
      expect(find.text('Video Bitrate Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('From target size'), findsOneWidget);
      expect(find.text('From video bitrate'), findsOneWidget);
      expect(find.text('Duration (seconds)'), findsOneWidget);
      expect(find.text('Audio bitrate (kbps)'), findsOneWidget);
      expect(find.text('Target size (MB)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Video bitrate estimate'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Video bitrate estimate'), findsOneWidget);
      expect(find.text('6538.7 kbps'), findsOneWidget);
      expect(find.text('500 MB'), findsOneWidget);
      expect(find.text('00:10:00'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: YamlCsvScreen()));
      expect(find.text('YAML to CSV Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Delimiter'), findsOneWidget);
      expect(find.text('Include header row'), findsOneWidget);
      expect(find.text('YAML input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('CSV output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('CSV output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: DtmfGeneratorScreen()));
      expect(find.text('DTMF Tone Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Digits (0-9, *, #, A-D)'), findsOneWidget);
      expect(find.text('Tone duration (ms)'), findsOneWidget);
      expect(find.text('Gap duration (ms)'), findsOneWidget);
      expect(find.text('Sample rate (Hz)'), findsOneWidget);
      expect(find.text('Amplitude (0–1)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Generate DTMF'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Generate DTMF'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: DiscordTimestampScreen()),
      );
      expect(find.text('Discord Timestamp Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Unix timestamp (seconds)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Discord timestamps'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Discord timestamps'), findsOneWidget);
      expect(find.text('2023-11-14 22:13:20 UTC'), findsOneWidget);
      expect(find.text('<t:1700000000:t>'), findsOneWidget);
      expect(find.text('<t:1700000000:F>'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: RegexExplainerScreen()));
      expect(find.text('Regex Explainer'), findsAtLeastNWidgets(1));
      expect(find.text('Regular expression'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Regex explanation'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Regex explanation'), findsOneWidget);
      expect(find.textContaining('Start anchor'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining('Bounded repetition'),
        findsAtLeastNWidgets(1),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WpaPskScreen()));
      expect(find.text('WPA PSK Generator'), findsAtLeastNWidgets(1));
      expect(find.text('SSID (network name)'), findsOneWidget);
      expect(find.text('Passphrase (8-63 ASCII characters)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('WPA/WPA2 PSK'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('WPA/WPA2 PSK'), findsOneWidget);
      expect(
        find.text(
          'f42c6fc52df0ebef9ebb4b90b38a5f902e83fe1b135a70e23aed762e9710a12e',
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: YamlTomlScreen()));
      expect(find.text('YAML ↔ TOML'), findsAtLeastNWidgets(1));
      expect(find.text('YAML input'), findsOneWidget);
      expect(find.text('TOML output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: JsonSchemaToTypescriptScreen()),
      );
      expect(find.text('JSON Schema to TypeScript'), findsAtLeastNWidgets(1));
      expect(find.text('Root type name'), findsOneWidget);
      expect(find.text('JSON Schema input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('TypeScript types'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('TypeScript types'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Rc4CipherScreen()));
      expect(find.text('RC4 Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Plaintext input'), findsOneWidget);
      expect(find.text('Key'), findsAtLeastNWidgets(1));
      expect(find.text('Hex → Text'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Cipher output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Cipher output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: MidiNoteConverterScreen()),
      );
      expect(find.text('MIDI Note Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Note name'), findsOneWidget);
      expect(find.text('A4 reference (Hz)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Note details'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Note details'), findsOneWidget);
      expect(find.text('440.00 Hz'), findsAtLeastNWidgets(1));
      expect(find.text('69'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: UuidInspectorScreen()));
      expect(find.text('UUID Inspector'), findsAtLeastNWidgets(1));
      expect(find.text('UUID string'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('UUID details'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('UUID details'), findsOneWidget);
      expect(find.text('Version 4 (random)'), findsOneWidget);
      expect(find.text('550e8400e29b41d4a716446655440000'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CidrMergeScreen()));
      expect(find.text('CIDR Merge Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('IPv4 addresses or CIDRs'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Merged CIDR ranges'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Merged CIDR ranges'), findsOneWidget);
      expect(find.text('Input networks'), findsOneWidget);
      expect(find.text('Merged networks'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: JwkInspectorScreen()));
      expect(find.text('JWK Inspector'), findsAtLeastNWidgets(1));
      expect(find.text('JWK JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('JWK details'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('JWK details'), findsOneWidget);
      expect(find.text('2048 bits'), findsOneWidget);
      expect(
        find.text('NzbLsXh8uDCcd-6MNwXF4W_7noWXFZAfHkxZsRGC9Xs'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: TempoDelayCalculatorScreen()),
      );
      expect(find.text('Tempo & Delay Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('BPM'), findsOneWidget);
      expect(find.text('Sample rate (Hz)'), findsOneWidget);
      expect(find.text('Tap tempo'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Delay times'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Delay times'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MojibakeFixerScreen()));
      expect(find.text('Mojibake Fixer'), findsAtLeastNWidgets(1));
      expect(find.text('Decoding charset'), findsOneWidget);
      expect(find.text('Mojibake text'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Repaired text'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Repaired text'), findsOneWidget);
      expect(find.text('Status'), findsOneWidget);
      expect(find.text('Repaired'), findsOneWidget);
      expect(find.text('Windows-1252'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: RfWavelengthCalculatorScreen()),
      );
      expect(find.text('RF Wavelength Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Frequency'), findsAtLeastNWidgets(1));
      expect(find.text('Frequency unit'), findsOneWidget);
      expect(find.text('Velocity factor'), findsAtLeastNWidgets(1));
      await tester.scrollUntilVisible(
        find.text('Wavelength & antenna lengths'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Wavelength & antenna lengths'), findsOneWidget);
      expect(find.text('UHF (300 MHz–3 GHz)'), findsOneWidget);
      expect(find.text('0.3454 m'), findsOneWidget);
      expect(find.text('0.4318 m'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: GitConflictResolverScreen()),
      );
      expect(find.text('Git Conflict Resolver'), findsAtLeastNWidgets(1));
      expect(find.text('Resolution strategy'), findsOneWidget);
      expect(find.text('Text with conflict markers'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Resolved text'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Resolved text'), findsOneWidget);
      expect(find.text('Conflicts found'), findsOneWidget);
      expect(find.text('Strategy'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: XxteaCipherScreen()));
      expect(find.text('XXTEA Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Plaintext input'), findsOneWidget);
      expect(find.text('Key'), findsAtLeastNWidgets(1));
      expect(find.text('Hex → Text'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Cipher output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Cipher output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ProtobufWireDecoderScreen()),
      );
      expect(find.text('Protobuf Wire Decoder'), findsAtLeastNWidgets(1));
      expect(find.text('Protobuf bytes (hex)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Decoded fields'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Decoded fields'), findsOneWidget);
      expect(find.text('Top-level fields'), findsOneWidget);
      expect(find.text('3 fields'), findsOneWidget);
      expect(find.text('17 bytes'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: GplPaletteConverterScreen()),
      );
      expect(find.text('GPL Palette Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Conversion'), findsOneWidget);
      expect(find.text('Palette input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Palette output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Palette output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: RoomModeCalculatorScreen()),
      );
      expect(find.text('Room Mode Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Length (m)'), findsOneWidget);
      expect(find.text('Width (m)'), findsOneWidget);
      expect(find.text('Height (m)'), findsOneWidget);
      expect(find.text('Max frequency (Hz)'), findsOneWidget);
      expect(find.text('Speed of sound (m/s)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Room modes'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Room modes'), findsOneWidget);
      expect(find.text('Total modes'), findsOneWidget);
      expect(find.text('43 modes'), findsOneWidget);
      expect(find.text('21 tangential'), findsOneWidget);
      expect(find.text('13 oblique'), findsOneWidget);
      expect(find.text('9 axial'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: JsonToZodScreen()));
      expect(find.text('JSON to Zod Schema'), findsAtLeastNWidgets(1));
      expect(find.text('Schema name'), findsOneWidget);
      expect(find.text('All properties required'), findsOneWidget);
      expect(find.text('Detect string formats'), findsOneWidget);
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Zod schema'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Zod schema'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MarkdownRstScreen()));
      expect(
        find.text('Markdown to reStructuredText'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Markdown input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('reStructuredText output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('reStructuredText output'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: FnvMurmurHashScreen()));
      expect(find.text('FNV & MurmurHash Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Text input'), findsOneWidget);
      expect(find.text('MurmurHash3 seed'), findsOneWidget);
      expect(find.text('Hex'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hash results'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Hash results'), findsOneWidget);
      expect(find.text('FNV-1a 32-bit'), findsOneWidget);
      expect(find.text('FNV-1a 64-bit'), findsOneWidget);
      expect(find.text('MurmurHash3 x86_32'), findsOneWidget);
      expect(find.text('0x4f9f2cab (1335831723)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: GearSpeedCalculatorScreen()),
      );
      expect(
        find.text('Gear Ratio & Speed Calculator'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Engine RPM'), findsOneWidget);
      expect(find.text('Gear ratio'), findsAtLeastNWidgets(1));
      expect(find.text('Final drive ratio'), findsAtLeastNWidgets(1));
      expect(find.text('Tire diameter (in)'), findsOneWidget);
      expect(find.text('Speed → RPM'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Gear & speed results'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Gear & speed results'), findsOneWidget);
      expect(find.text('56.60 mph (91.08 km/h)'), findsOneWidget);
      expect(find.text('731.71 RPM'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: CopticDateConverterScreen()),
      );
      expect(find.text('Coptic Date Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Gregorian date (YYYY-MM-DD)'), findsOneWidget);
      expect(find.text('Coptic → Gregorian'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Date conversion'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Date conversion'), findsOneWidget);
      expect(find.text('1 Thout 1741'), findsOneWidget);
      expect(find.text('1741-01-01'), findsOneWidget);
    },
  );

  testWidgets(
    'Hill cipher, CSV delimiter, DKIM, wavelength, and GraphQL render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: HillCipherScreen()));
      expect(find.text('Hill Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Plaintext'), findsOneWidget);
      expect(find.text('Key matrix'), findsOneWidget);
      expect(find.text('Encrypt'), findsOneWidget);
      await tester.tap(find.text('Decrypt'));
      await tester.pump();
      expect(find.text('Ciphertext'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'HIAT');
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Strip trailing X padding'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Strip trailing X padding'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Cipher output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Cipher output'), findsOneWidget);
      expect(find.text('HELP'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: CsvDelimiterConverterScreen()),
      );
      expect(find.text('CSV Delimiter Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Input delimiter'), findsOneWidget);
      expect(find.text('Output delimiter'), findsOneWidget);
      expect(find.text('Quote all fields'), findsOneWidget);
      expect(find.text('Delimited text input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Converted output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Converted output'), findsOneWidget);
      expect(
        find.text(
          'name\tcity\tnote\n'
          'Ada\tLondon\tHello, world\n'
          'Bob\tParis\t"Says ""hi"""\n',
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: DkimValidatorScreen()));
      expect(find.text('DKIM Record Validator'), findsAtLeastNWidgets(1));
      expect(find.text('DKIM DNS TXT record'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('DKIM record details'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('DKIM record details'), findsOneWidget);
      expect(find.text('Valid DKIM key record'), findsOneWidget);
      expect(find.text('DKIM1'), findsOneWidget);
      expect(find.text('rsa'), findsOneWidget);
      expect(find.text('3 bytes'), findsOneWidget);
      expect(find.text('sha256, sha512'), findsOneWidget);
      expect(find.text('Example key'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: WavelengthColorConverterScreen()),
      );
      expect(
        find.text('Wavelength to Color Converter'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Wavelength (nm)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Spectral color'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Spectral color'), findsOneWidget);
      expect(find.text('Blue'), findsOneWidget);
      expect(find.text('#00D5FF'), findsOneWidget);
      expect(find.text('rgb(0, 213, 255)'), findsOneWidget);
      expect(find.text('624.57 THz'), findsOneWidget);
      expect(find.text('2.583 eV'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, '650');
      await tester.pump();
      expect(find.text('#FF0000'), findsOneWidget);
      expect(find.text('Red'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: GraphqlTypescriptScreen()),
      );
      expect(find.text('GraphQL to TypeScript Types'), findsAtLeastNWidgets(1));
      expect(find.text('GraphQL SDL input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('TypeScript types'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('TypeScript types'), findsOneWidget);
      expect(
        find.textContaining('export interface User {'),
        findsAtLeastNWidgets(1),
      );
      expect(
        find.textContaining('export type Role = "ADMIN" | "USER" | "GUEST";'),
        findsAtLeastNWidgets(1),
      );
    },
  );

  testWidgets(
    'Markdown Org, JSON Schema Zod, MTA-STS, CIELAB, and MIDI screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: MarkdownOrgScreen()));
      expect(find.text('Markdown to Org Mode'), findsAtLeastNWidgets(1));
      expect(find.text('Markdown input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Org mode output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Org mode output'), findsOneWidget);
      expect(
        find.textContaining('Write *bold*, /italic/, =code=, +strike+'),
        findsAtLeastNWidgets(1),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: JsonSchemaZodScreen()));
      expect(find.text('JSON Schema to Zod'), findsAtLeastNWidgets(1));
      expect(find.text('Root schema name'), findsOneWidget);
      expect(find.text('JSON Schema input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Zod schema'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Zod schema'), findsOneWidget);
      expect(
        find.textContaining('export const RootSchema = z.object({'),
        findsAtLeastNWidgets(1),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MtaStsValidatorScreen()));
      expect(find.text('MTA-STS Policy Validator'), findsAtLeastNWidgets(1));
      expect(find.text('Policy file'), findsOneWidget);
      expect(find.text('DNS TXT record'), findsOneWidget);
      expect(find.text('MTA-STS policy file'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('MTA-STS validation'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('MTA-STS validation'), findsOneWidget);
      expect(find.text('Valid MTA-STS policy'), findsOneWidget);
      expect(find.text('STSv1'), findsOneWidget);
      expect(find.text('enforce'), findsOneWidget);
      expect(find.text('mail.example.com, *.example.net'), findsOneWidget);

      await tester.ensureVisible(find.text('DNS TXT record'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('DNS TXT record'));
      await tester.pump();
      expect(find.text('MTA-STS DNS TXT record'), findsOneWidget);
      expect(find.text('Valid MTA-STS DNS record'), findsOneWidget);
      expect(find.text('20240101000000Z'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: CielabColorConverterScreen()),
      );
      expect(find.text('sRGB ↔ CIELAB Converter'), findsAtLeastNWidgets(1));
      expect(find.text('RGB → Lab'), findsOneWidget);
      expect(find.text('Lab → RGB'), findsOneWidget);
      expect(find.text('XYZ → RGB'), findsOneWidget);
      expect(find.text('sRGB color'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '#FF0000');
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('CIELAB / XYZ results'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('CIELAB / XYZ results'), findsOneWidget);
      expect(find.text('#FF0000'), findsAtLeastNWidgets(1));
      expect(find.text('rgb(255, 0, 0)'), findsOneWidget);
      expect(find.text('L 53.241  a 80.092  b 67.203'), findsOneWidget);
      expect(find.text('X 41.246  Y 21.267  Z 1.933'), findsOneWidget);
      expect(find.text('lab(53.24% 80.09 67.20)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: MidiFileInspectorScreen()),
      );
      expect(find.text('MIDI File Inspector'), findsAtLeastNWidgets(1));
      expect(find.text('Pick MIDI file'), findsOneWidget);
      expect(find.text('MIDI file bytes (hex)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('MIDI file summary'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('MIDI file summary'), findsOneWidget);
      expect(find.text('1 (multi-track)'), findsOneWidget);
      expect(find.text('2 (declared 2)'), findsOneWidget);
      expect(find.text('480 PPQ'), findsOneWidget);
      expect(find.text('120.00 BPM (500000 µs/quarter)'), findsOneWidget);
      expect(find.text('4/4'), findsOneWidget);
      expect(find.text('C major'), findsOneWidget);
      expect(find.text('Tempo Track, Piano'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Track 2: Piano'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Track 2: Piano'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining('Events 7 · Notes 2/2'),
        findsAtLeastNWidgets(1),
      );
    },
  );

  testWidgets(
    'Scrypt, Java Properties, CSS clamp, image trim, and Scytale screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: ScryptScreen()));
      expect(find.text('Scrypt Key Derivation'), findsAtLeastNWidgets(1));
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Salt'), findsOneWidget);
      expect(find.text('Cost N'), findsOneWidget);
      expect(find.text('Block size r'), findsOneWidget);
      expect(find.text('Parallelism p'), findsOneWidget);
      expect(find.text('Key length (bytes)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Derived key'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Derived key'), findsOneWidget);
      expect(
        find.text(
          '27b418c674c769d12501fbb1f53bac32df6514c0f28d043872b148b348961a79',
        ),
        findsOneWidget,
      );
      expect(
        find.text('J7QYxnTHadElAfux9TusMt9lFMDyjQQ4crFIs0iWGnk='),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: PropertiesJsonScreen()));
      expect(find.text('Java Properties ↔ JSON'), findsAtLeastNWidgets(1));
      expect(find.text('Properties → JSON'), findsOneWidget);
      expect(find.text('JSON → Properties'), findsOneWidget);
      expect(find.text('Java properties input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('JSON output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('JSON output'), findsOneWidget);
      expect(
        find.textContaining('"app.name": "Demo App"'),
        findsAtLeastNWidgets(1),
      );
      await tester.ensureVisible(find.text('JSON → Properties'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('JSON → Properties'));
      await tester.pump();
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Properties output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Properties output'), findsOneWidget);
      expect(
        find.textContaining('app.name=Demo App\napp.port=8080'),
        findsAtLeastNWidgets(1),
      );
      expect(find.textContaining('features.0=search'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CssClampScreen()));
      expect(find.text('CSS Clamp Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Minimum size (px)'), findsOneWidget);
      expect(find.text('Maximum size (px)'), findsOneWidget);
      expect(find.text('Minimum viewport (px)'), findsOneWidget);
      expect(find.text('Maximum viewport (px)'), findsOneWidget);
      expect(find.text('Root font size (px)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Clamp output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Clamp output'), findsOneWidget);
      expect(
        find.text('font-size: clamp(16px, 0.5rem + 2vw, 32px);'),
        findsOneWidget,
      );
      expect(find.text('clamp(16px, 0.5rem + 2vw, 32px)'), findsOneWidget);
      expect(find.text('0.5rem + 2vw'), findsOneWidget);
      expect(find.text('clamp(16px, 8px + 2vw, 32px)'), findsOneWidget);
      expect(find.text('2vw per 100vw'), findsOneWidget);
      expect(find.text('16px'), findsOneWidget);
      expect(find.text('32px'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageTrimScreen()));
      expect(
        find.text('Image Trim Transparent Borders'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Pick Image'), findsOneWidget);
      expect(find.text('Background mode'), findsOneWidget);
      expect(find.text('Transparent'), findsOneWidget);
      expect(find.text('Tolerance: 0'), findsOneWidget);
      expect(find.text('Padding: 0 px'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Trim Image'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Trim Image'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ScytaleCipherScreen()));
      expect(find.text('Scytale Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Plaintext'), findsOneWidget);
      expect(find.text('Diameter (columns)'), findsOneWidget);
      expect(find.text('Encrypt'), findsOneWidget);
      await tester.tap(find.text('Decrypt'));
      await tester.pump();
      expect(find.text('Ciphertext'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'HORE LLWDLO');
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Cipher output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Cipher output'), findsOneWidget);
      expect(find.text('HELLO WORLD'), findsOneWidget);
    },
  );

  testWidgets(
    'JSON Swift, Markdown MediaWiki, CAA, holidays, and Autokey screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: JsonToSwiftScreen()));
      expect(find.text('JSON to Swift Codable'), findsAtLeastNWidgets(1));
      expect(find.text('Root struct name'), findsOneWidget);
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Swift Codable output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Swift Codable output'), findsOneWidget);
      expect(
        find.textContaining('struct Root: Codable {'),
        findsAtLeastNWidgets(1),
      );
      expect(
        find.textContaining('let firstName: String'),
        findsAtLeastNWidgets(1),
      );
      expect(
        find.textContaining('case firstName = "first-name"'),
        findsAtLeastNWidgets(1),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: MarkdownMediaWikiScreen()),
      );
      expect(find.text('Markdown to MediaWiki'), findsAtLeastNWidgets(1));
      expect(find.text('Markdown input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('MediaWiki output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('MediaWiki output'), findsOneWidget);
      expect(
        find.textContaining("Write '''bold''', ''italic'', <code>code</code>"),
        findsAtLeastNWidgets(1),
      );
      expect(find.textContaining('= Project Guide ='), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CaaValidatorScreen()));
      expect(find.text('CAA Record Validator'), findsAtLeastNWidgets(1));
      expect(find.text('CAA record'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('CAA record validation'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('CAA record validation'), findsOneWidget);
      expect(find.text('Valid CAA record'), findsOneWidget);
      expect(find.text('0 (non-critical)'), findsOneWidget);
      expect(find.text('issue'), findsOneWidget);
      expect(find.text('letsencrypt.org'), findsAtLeastNWidgets(1));
      expect(find.text('None'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: UsFederalHolidaysScreen()),
      );
      expect(
        find.text('US Federal Holidays Calculator'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Year'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Federal holidays'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Federal holidays'), findsOneWidget);
      expect(find.text('11 federal holidays in 2026'), findsOneWidget);
      expect(find.text("New Year's Day"), findsOneWidget);
      expect(find.text('Martin Luther King Jr. Day'), findsOneWidget);
      expect(find.text('2026-01-01'), findsOneWidget);
      expect(find.text('2026-07-04 (observed 2026-07-03)'), findsOneWidget);
      expect(find.text('2026-12-25'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: AutokeyCipherScreen()));
      expect(find.text('Autokey Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Plaintext'), findsOneWidget);
      expect(find.text('Autokey key'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Cipher output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Cipher output'), findsOneWidget);
      expect(find.text('QNXEPVYTWTWP'), findsOneWidget);
    },
  );

  testWidgets(
    'HKDF, DTMF decoder, subtitle plain text, JSON PHP, and image flatten '
    'screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: HkdfScreen()));
      expect(find.text('HKDF Key Derivation'), findsAtLeastNWidgets(1));
      expect(find.text('IKM (input key material)'), findsOneWidget);
      expect(find.text('Salt'), findsOneWidget);
      expect(find.text('Info'), findsOneWidget);
      expect(find.text('Hash algorithm'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining(
          'bd21a66b4a047b3443e4258cae8060cea38495c4029e04506d918f790efc6272',
        ),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Derived key'), findsOneWidget);
      expect(
        find.textContaining(
          'bd21a66b4a047b3443e4258cae8060cea38495c4029e04506d918f790efc6272',
        ),
        findsAtLeastNWidgets(1),
      );
      await tester.scrollUntilVisible(
        find.text('SHA-256, 32 bytes'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('SHA-256, 32 bytes'), findsOneWidget);
      expect(
        find.textContaining(
          'd551c3d6a7de1107ddd6a3702f87d055f57d840dd5d19988f4330fbf682c2333',
        ),
        findsAtLeastNWidgets(1),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: DtmfDecoderScreen()));
      expect(find.text('DTMF Decoder'), findsAtLeastNWidgets(1));
      expect(find.text('Pick WAV file'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Decoded DTMF'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Decoded DTMF'), findsOneWidget);
      expect(
        find.text('Pick a WAV file to decode DTMF tones.'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: SubtitlePlainScreen()));
      expect(find.text('Subtitle to Plain Text'), findsAtLeastNWidgets(1));
      expect(find.text('Include timestamps'), findsOneWidget);
      expect(find.text('Preserve cue line breaks'), findsOneWidget);
      expect(find.text('Subtitle input (SRT or WebVTT)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Plain text output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Plain text output'), findsOneWidget);
      expect(find.textContaining('Hello world!'), findsAtLeastNWidgets(1));
      expect(find.textContaining('Bye & thanks.'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: JsonToPhpScreen()));
      expect(find.text('JSON to PHP Class'), findsAtLeastNWidgets(1));
      expect(find.text('Root class name'), findsOneWidget);
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('PHP classes'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('PHP classes'), findsOneWidget);
      expect(find.textContaining('class Root'), findsAtLeastNWidgets(1));
      expect(find.textContaining('class Address'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining(r'public string $name;'),
        findsAtLeastNWidgets(1),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageFlattenScreen()));
      expect(find.text('Image Flatten Background'), findsAtLeastNWidgets(1));
      expect(find.text('Pick Image'), findsOneWidget);
      expect(find.text('Background color'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      expect(find.text('PNG'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Flatten Image'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Flatten Image'), findsOneWidget);
    },
  );

  testWidgets(
    'Markdown Typst, MessagePack, SHA-3, image convolution, and JSON GraphQL '
    'screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: MarkdownTypstScreen()));
      expect(find.text('Markdown to Typst'), findsAtLeastNWidgets(1));
      expect(find.text('Markdown input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Typst output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Typst output'), findsOneWidget);
      expect(find.textContaining('= Project Guide'), findsAtLeastNWidgets(1));
      expect(find.textContaining('#strike[strike]'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining('#link("https://example.com")[links]'),
        findsAtLeastNWidgets(1),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MessagePackScreen()));
      expect(find.text('MessagePack Encoder/Decoder'), findsAtLeastNWidgets(1));
      expect(find.text('Encode'), findsOneWidget);
      expect(find.text('Decode'), findsOneWidget);
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('MessagePack hex output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('MessagePack hex output'), findsOneWidget);
      expect(find.textContaining('84 A4 6E 61 6D 65'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Sha3Screen()));
      expect(find.text('SHA-3 / Keccak Hasher'), findsAtLeastNWidgets(1));
      expect(find.text('Input text'), findsOneWidget);
      expect(find.text('Hash algorithm'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hex digest'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Hex digest'), findsOneWidget);
      expect(find.text('Base64'), findsOneWidget);
      expect(find.text('SHA3-256'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: ImageConvolutionScreen()),
      );
      expect(find.text('Image Convolution Matrix'), findsAtLeastNWidgets(1));
      expect(find.text('Pick Image'), findsOneWidget);
      expect(find.text('Preset'), findsOneWidget);
      expect(find.text('Sharpen'), findsOneWidget);
      expect(find.text('Kernel (3×3)'), findsOneWidget);
      expect(find.text('Divisor'), findsOneWidget);
      expect(find.text('Bias'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Apply Convolution'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Apply Convolution'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: JsonToGraphqlScreen()));
      expect(find.text('JSON to GraphQL Schema'), findsAtLeastNWidgets(1));
      expect(find.text('Root type name'), findsOneWidget);
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('GraphQL schema'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('GraphQL schema'), findsOneWidget);
      expect(find.textContaining('scalar JSON'), findsAtLeastNWidgets(1));
      expect(find.textContaining('type Root {'), findsAtLeastNWidgets(1));
      expect(find.textContaining('address: Address!'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining('contacts: [Contact!]!'),
        findsAtLeastNWidgets(1),
      );
    },
  );

  testWidgets(
    'JSON C++, Org Markdown, BLAKE2b, developer timestamp, and image overlay '
    'screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: JsonToCppScreen()));
      expect(find.text('JSON to C++ Struct'), findsAtLeastNWidgets(1));
      expect(find.text('Root struct name'), findsOneWidget);
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('C++ structs'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('C++ structs'), findsOneWidget);
      expect(find.textContaining('struct Root {'), findsAtLeastNWidgets(1));
      expect(find.textContaining('struct Address {'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining(r'std::optional<JsonValue> nickname{};'),
        findsAtLeastNWidgets(1),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: OrgMarkdownScreen()));
      expect(find.text('Org Mode to Markdown'), findsAtLeastNWidgets(1));
      expect(find.text('Org input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Markdown output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Markdown output'), findsOneWidget);
      expect(find.textContaining('# Overview'), findsAtLeastNWidgets(1));
      expect(find.textContaining('**bold**'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining('[links](https://example.com)'),
        findsAtLeastNWidgets(1),
      );
      expect(find.textContaining('## Features'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Blake2Screen()));
      expect(find.text('BLAKE2b Hasher'), findsAtLeastNWidgets(1));
      expect(find.text('Input text'), findsOneWidget);
      expect(find.text('Key (optional)'), findsOneWidget);
      expect(find.text('Digest length (bytes)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hex digest'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Hex digest'), findsOneWidget);
      expect(find.text('Base64'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: DeveloperTimestampScreen()),
      );
      expect(
        find.text('Developer Timestamp Converter'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Timestamp value'), findsOneWidget);
      expect(find.text('Input format'), findsOneWidget);
      expect(find.text('Unix seconds'), findsAtLeastNWidgets(1));
      await tester.scrollUntilVisible(
        find.textContaining('134116992000000000'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Windows FILETIME'), findsOneWidget);
      expect(
        find.textContaining('134116992000000000'),
        findsAtLeastNWidgets(1),
      );
      await tester.scrollUntilVisible(
        find.text('46023'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('46023'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ImageOverlayScreen()));
      expect(find.text('Image Overlay'), findsAtLeastNWidgets(1));
      expect(find.text('Pick Background Image'), findsOneWidget);
      expect(find.text('Pick Overlay Image'), findsOneWidget);
      expect(find.text('Position'), findsOneWidget);
      expect(find.text('Center'), findsOneWidget);
      expect(find.text('Offset X'), findsOneWidget);
      expect(find.text('Offset Y'), findsOneWidget);
      expect(find.textContaining('Opacity: 100%'), findsOneWidget);
      expect(find.textContaining('Scale: 1.00×'), findsOneWidget);
      expect(find.text('Output format'), findsOneWidget);
      expect(find.text('PNG'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Composite Images'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Composite Images'), findsOneWidget);
    },
  );

  testWidgets(
    'JSON Ruby, AsciiDoc Markdown, ChaCha20, MIDI CSV, and GPS coordinate '
    'screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: JsonToRubyScreen()));
      expect(find.text('JSON to Ruby Class'), findsAtLeastNWidgets(1));
      expect(find.text('Root class name'), findsOneWidget);
      expect(find.text('JSON input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Ruby classes'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ruby classes'), findsOneWidget);
      expect(find.textContaining('class Root'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining('attr_accessor :id, :name'),
        findsAtLeastNWidgets(1),
      );
      expect(find.textContaining('def initialize('), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: AsciiDocMarkdownScreen()),
      );
      expect(find.text('AsciiDoc to Markdown'), findsAtLeastNWidgets(1));
      expect(find.text('AsciiDoc input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Markdown output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Markdown output'), findsOneWidget);
      expect(find.textContaining('# Project Guide'), findsAtLeastNWidgets(1));
      expect(find.textContaining('**bold**'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining('[links](https://example.com)'),
        findsAtLeastNWidgets(1),
      );
      expect(find.textContaining('```dart'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ChaCha20Screen()));
      expect(find.text('ChaCha20 Cipher'), findsAtLeastNWidgets(1));
      expect(find.text('Encrypt'), findsOneWidget);
      expect(find.text('Decrypt'), findsOneWidget);
      expect(find.text('Key (hex)'), findsOneWidget);
      expect(find.text('Nonce (hex)'), findsOneWidget);
      expect(find.text('Counter'), findsOneWidget);
      expect(find.text('Plaintext'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Ciphertext hex'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ciphertext hex'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MidiCsvScreen()));
      expect(find.text('MIDI to CSV Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Pick MIDI file'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('MIDI notes CSV'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('MIDI notes CSV'), findsOneWidget);
      expect(
        find.text('Pick a MIDI file to export note events as CSV.'),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: GpsCoordinatesScreen()));
      expect(find.text('GPS Coordinate Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Latitude'), findsOneWidget);
      expect(find.text('Longitude'), findsOneWidget);
      expect(find.text('Geohash precision'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Converted coordinates'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Converted coordinates'), findsOneWidget);
      expect(find.textContaining('40°42′46.08″N'), findsAtLeastNWidgets(1));
      expect(find.textContaining('dr5regw3p'), findsAtLeastNWidgets(1));
      await tester.scrollUntilVisible(
        find.text('Decoded geohash'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Decoded geohash'), findsOneWidget);
      expect(find.textContaining('42.604980'), findsAtLeastNWidgets(1));
      expect(find.textContaining('-5.603027'), findsAtLeastNWidgets(1));
    },
  );

  testWidgets(
    'Poly1305, reStructuredText Markdown, MIDI WAV, radiation, and gzip '
    'screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: Poly1305Screen()));
      expect(find.text('Poly1305 MAC'), findsAtLeastNWidgets(1));
      expect(find.text('Key (hex)'), findsOneWidget);
      expect(find.text('Message'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Authentication tag'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Authentication tag'), findsOneWidget);
      expect(
        find.textContaining('a8061dc1305136c6c22b8baf0c0127a9'),
        findsAtLeastNWidgets(1),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: RstMarkdownScreen()));
      expect(
        find.text('reStructuredText to Markdown'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('reStructuredText input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Markdown output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Markdown output'), findsOneWidget);
      expect(find.textContaining('# Project Guide'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining('[links](https://example.com)'),
        findsAtLeastNWidgets(1),
      );
      expect(find.textContaining('```dart'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MidiWavScreen()));
      expect(find.text('MIDI to WAV Renderer'), findsAtLeastNWidgets(1));
      expect(find.text('Pick MIDI file'), findsOneWidget);
      expect(find.text('Waveform'), findsOneWidget);
      expect(find.text('Sine'), findsAtLeastNWidgets(1));
      expect(find.text('Sample rate'), findsOneWidget);
      expect(find.text('Gain'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Render WAV'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Render WAV'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(home: RadiationConverterScreen()),
      );
      expect(find.text('Radiation Unit Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Quantity'), findsOneWidget);
      expect(find.text('Radioactivity'), findsAtLeastNWidgets(1));
      expect(find.text('Value'), findsOneWidget);
      expect(find.text('From unit'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Conversion results'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Conversion results'), findsOneWidget);
      expect(find.text('Becquerel (Bq)'), findsAtLeastNWidgets(1));
      expect(find.text('1 Bq'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: GzipScreen()));
      expect(
        find.text('Gzip Compressor / Decompressor'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Compress'), findsOneWidget);
      expect(find.text('Decompress'), findsOneWidget);
      expect(find.text('Plain text'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Gzip Base64'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Gzip Base64'), findsAtLeastNWidgets(1));
      expect(find.textContaining('H4sI'), findsAtLeastNWidgets(1));
    },
  );
  testWidgets(
    'ChaCha20-Poly1305, Markdown Jira, CSV MIDI, weather comfort, and WiFi QR '
    'screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: ChaCha20Poly1305Screen()),
      );
      expect(find.text('ChaCha20-Poly1305 AEAD'), findsAtLeastNWidgets(1));
      expect(find.text('Encrypt'), findsOneWidget);
      expect(find.text('Decrypt'), findsOneWidget);
      expect(find.text('Key (hex)'), findsOneWidget);
      expect(find.text('Nonce (hex)'), findsOneWidget);
      expect(find.text('AAD'), findsOneWidget);
      expect(find.text('Plaintext'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Ciphertext (hex)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ciphertext (hex)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Tag (hex)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Tag (hex)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MarkdownJiraScreen()));
      expect(find.text('Markdown ↔ Jira Wiki'), findsAtLeastNWidgets(1));
      expect(find.text('Markdown → Jira'), findsOneWidget);
      expect(find.text('Jira → Markdown'), findsOneWidget);
      expect(find.text('Markdown input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Jira wiki output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Jira wiki output'), findsOneWidget);
      expect(find.textContaining('h1. Project Guide'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining('[links|https://example.com]'),
        findsAtLeastNWidgets(1),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CsvMidiScreen()));
      expect(find.text('CSV to MIDI Converter'), findsAtLeastNWidgets(1));
      expect(find.text('Note events CSV'), findsOneWidget);
      expect(find.text('Tempo (BPM)'), findsOneWidget);
      expect(find.text('Ticks per quarter'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('MIDI summary'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('MIDI summary'), findsOneWidget);
      expect(find.text('Notes: 3'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Create MIDI file'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Create MIDI file'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WeatherComfortScreen()));
      expect(
        find.text('Wind Chill & Heat Index Calculator'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Temperature'), findsOneWidget);
      expect(find.text('Temperature unit'), findsOneWidget);
      expect(find.text('Celsius'), findsAtLeastNWidgets(1));
      expect(find.text('Wind speed'), findsOneWidget);
      expect(find.text('Wind speed unit'), findsOneWidget);
      expect(find.text('Relative humidity (%)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Comfort indices'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Comfort indices'), findsOneWidget);
      expect(find.text('Wind chill'), findsOneWidget);
      expect(find.text('Heat index'), findsOneWidget);
      expect(find.text('7.4°C'), findsAtLeastNWidgets(1));
      expect(find.text('10.0°C'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: WifiQrScreen()));
      expect(find.text('WiFi QR Code Generator'), findsAtLeastNWidgets(1));
      expect(find.text('Network name (SSID)'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Security'), findsOneWidget);
      expect(find.text('WPA/WPA2'), findsAtLeastNWidgets(1));
      expect(find.text('Hidden network'), findsAtLeastNWidgets(1));
      await tester.scrollUntilVisible(
        find.text('WiFi QR preview'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('WiFi QR preview'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('WiFi QR payload'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('WiFi QR payload'), findsOneWidget);
      expect(
        find.textContaining('WIFI:T:WPA;S:Dexor Guest;P:offline-tools;;'),
        findsAtLeastNWidgets(1),
      );
      await tester.scrollUntilVisible(
        find.text('Save QR PNG'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Save QR PNG'), findsOneWidget);
    },
  );
  testWidgets(
    'Dew point, Snowflake ID, MIDI transposer, TOML formatter, and BBCode '
    'screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: DewPointScreen()));
      expect(
        find.text('Dew Point & Humidity Calculator'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Temperature'), findsOneWidget);
      expect(find.text('Temperature unit'), findsOneWidget);
      expect(find.text('Celsius'), findsAtLeastNWidgets(1));
      expect(find.text('Relative humidity (%)'), findsOneWidget);
      expect(find.text('Pressure (hPa)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Humidity results'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Humidity results'), findsOneWidget);
      expect(find.text('Dew point'), findsOneWidget);
      expect(find.text('9.26°C'), findsOneWidget);
      expect(find.text('Dew point spread'), findsOneWidget);
      expect(find.text('Vapor pressure'), findsOneWidget);
      expect(find.text('11.66 hPa'), findsOneWidget);
      expect(find.text('8.62 g/m³'), findsOneWidget);
      expect(find.text('7.24 g/kg'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: SnowflakeIdScreen()));
      expect(
        find.text('Snowflake ID Generator & Decoder'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Generate'), findsOneWidget);
      expect(find.text('Decode'), findsOneWidget);
      expect(find.text('Epoch (ms)'), findsAtLeastNWidgets(1));
      expect(find.text('Datacenter ID (0–31)'), findsOneWidget);
      expect(find.text('Worker ID (0–31)'), findsOneWidget);
      expect(find.text('Sequence (0–4095)'), findsOneWidget);
      expect(find.text('Timestamp (ms, optional)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Generate Snowflake ID'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Generate Snowflake ID'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Generated Snowflake ID'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Generated Snowflake ID'), findsOneWidget);
      expect(find.text('Hex'), findsOneWidget);
      expect(find.text('Worker'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: MidiTransposeScreen()));
      expect(find.text('MIDI Transposer'), findsAtLeastNWidgets(1));
      expect(find.text('Pick MIDI file'), findsOneWidget);
      expect(find.text('Semitones'), findsOneWidget);
      expect(find.text('Output tempo (BPM)'), findsOneWidget);
      expect(find.text('Ticks per quarter'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Transpose MIDI'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Transpose MIDI'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: TomlFormatterScreen()));
      expect(find.text('TOML Formatter'), findsAtLeastNWidgets(1));
      expect(find.text('TOML input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Formatted TOML'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Formatted TOML'), findsOneWidget);
      expect(find.textContaining('title = "Dexor"'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining('host = "localhost"'),
        findsAtLeastNWidgets(1),
      );
      expect(
        find.textContaining('tags = ["offline", "tools"]'),
        findsAtLeastNWidgets(1),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: BbcodeMarkdownScreen()));
      expect(find.text('BBCode to Markdown'), findsAtLeastNWidgets(1));
      expect(find.text('BBCode input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Markdown output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Markdown output'), findsOneWidget);
      expect(find.textContaining('**Bold**'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining('[Example](https://example.com)'),
        findsAtLeastNWidgets(1),
      );
      expect(
        find.textContaining('- Offline processing'),
        findsAtLeastNWidgets(1),
      );
    },
  );
  testWidgets(
    'BLAKE3, resistor color code, GPX track, CRC wide, and LaTeX Markdown '
    'screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: Blake3Screen()));
      expect(find.text('BLAKE3 Hasher'), findsAtLeastNWidgets(1));
      expect(find.text('Mode'), findsOneWidget);
      expect(find.text('Standard hash'), findsAtLeastNWidgets(1));
      expect(find.text('Output length'), findsOneWidget);
      expect(find.text('Input text'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('BLAKE3 digest'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('BLAKE3 digest'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: ResistorColorScreen()));
      expect(
        find.text('Resistor Color Code Calculator'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Bands → Value'), findsOneWidget);
      expect(find.text('Value → Bands'), findsOneWidget);
      expect(find.text('Band count'), findsOneWidget);
      expect(find.text('Band 1'), findsAtLeastNWidgets(1));
      await tester.scrollUntilVisible(
        find.text('Resistor value'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Resistor value'), findsOneWidget);
      expect(find.text('1 kΩ'), findsAtLeastNWidgets(1));
      expect(find.text('±5%'), findsAtLeastNWidgets(1));
      expect(find.text('950 Ω – 1.05 kΩ'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: GpxTrackScreen()));
      expect(find.text('GPX Track Analyzer'), findsAtLeastNWidgets(1));
      expect(find.text('GPX XML'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Track summary'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Track summary'), findsOneWidget);
      expect(find.text('247 m'), findsAtLeastNWidgets(1));
      expect(find.text('6.0 m'), findsAtLeastNWidgets(1));
      expect(find.text('00:02:00'), findsAtLeastNWidgets(1));
      expect(find.text('7.40 km/h'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: CrcWideScreen()));
      expect(find.text('CRC-32C & CRC-64 Calculator'), findsAtLeastNWidgets(1));
      expect(find.text('Algorithm'), findsOneWidget);
      expect(find.text('CRC-32C (Castagnoli)'), findsAtLeastNWidgets(1));
      expect(find.text('Input text'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Checksum'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Checksum'), findsOneWidget);
      expect(find.textContaining('e3069283'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: LatexMarkdownScreen()));
      expect(find.text('LaTeX to Markdown'), findsAtLeastNWidgets(1));
      expect(find.text('LaTeX input'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Markdown output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Markdown output'), findsOneWidget);
      expect(find.textContaining('# Introduction'), findsAtLeastNWidgets(1));
      expect(find.textContaining('**bold**'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining('[Example](https://example.com)'),
        findsAtLeastNWidgets(1),
      );
      expect(find.textContaining('- First item'), findsAtLeastNWidgets(1));
    },
  );
  testWidgets(
    'Ed25519, Argon2id, LZ4, AIFF/WAV, and PNG chunk inspector screens '
    'render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: Argon2idScreen()));
      expect(find.text('Argon2id Password Hasher'), findsAtLeastNWidgets(1));
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Salt (UTF-8)'), findsOneWidget);
      expect(find.text('Memory (KiB)'), findsOneWidget);
      expect(find.text('Iterations'), findsOneWidget);
      expect(find.text('Parallelism'), findsOneWidget);
      expect(find.text('Tag length (bytes)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Argon2id hash'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Argon2id hash'), findsOneWidget);
      expect(
        find.textContaining(r'$argon2id$v=19$m=64,t=3,p=1$'),
        findsAtLeastNWidgets(1),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Ed25519Screen()));
      expect(find.text('Ed25519 Signer & Verifier'), findsAtLeastNWidgets(1));
      expect(find.text('Sign'), findsAtLeastNWidgets(1));
      expect(find.text('Verify'), findsAtLeastNWidgets(1));
      expect(find.text('Seed (hex)'), findsOneWidget);
      expect(find.text('Message'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Key & signature'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Key & signature'), findsOneWidget);
      expect(
        find.textContaining('Public key: d75a9801'),
        findsAtLeastNWidgets(1),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Lz4Screen()));
      expect(
        find.text('LZ4 Block Compressor & Decompressor'),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Compress'), findsAtLeastNWidgets(1));
      expect(find.text('Decompress'), findsAtLeastNWidgets(1));
      expect(find.text('Input text'), findsOneWidget);
      await tester.tap(find.text('Decompress').first);
      await tester.pump();
      expect(find.text('LZ4 Base64'), findsAtLeastNWidgets(1));
      await tester.scrollUntilVisible(
        find.text('Decompressed text'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Decompressed text'), findsOneWidget);
      expect(find.textContaining('Hello LZ4'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: AiffWavScreen()));
      expect(find.text('AIFF ↔ WAV Audio Converter'), findsAtLeastNWidgets(1));
      expect(find.text('AIFF → WAV'), findsAtLeastNWidgets(1));
      expect(find.text('WAV → AIFF'), findsAtLeastNWidgets(1));
      expect(find.text('AIFF Base64'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('WAV Base64'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('WAV Base64'), findsOneWidget);
      expect(find.textContaining('8000 Hz'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: PngChunksScreen()));
      expect(find.text('PNG Chunk Inspector'), findsAtLeastNWidgets(1));
      expect(find.text('Pick PNG'), findsOneWidget);
      expect(find.text('PNG Base64'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('PNG summary'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('PNG summary'), findsOneWidget);
      expect(
        find.text(
          '2 × 2 · 8-bit · Truecolor RGBA · Non-interlaced · 9 chunk(s)',
        ),
        findsAtLeastNWidgets(1),
      );
      await tester.scrollUntilVisible(
        find.text('Embedded text'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Embedded text'), findsOneWidget);
      expect(
        find.textContaining('Dexor PNG chunk inspector'),
        findsAtLeastNWidgets(1),
      );
      await tester.scrollUntilVisible(
        find.text('Chunks (9)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Chunks (9)'), findsOneWidget);
      expect(
        find.textContaining('IHDR · 13 byte(s) · CRC ok'),
        findsAtLeastNWidgets(1),
      );
    },
  );
  testWidgets(
    'AES-GCM, FLAC metadata, XML/YAML, ASN.1 DER, and GIF frame inspector '
    'screens render',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: AesGcmScreen()));
      expect(find.text('AES-GCM Encryption'), findsAtLeastNWidgets(1));
      expect(find.text('Encrypt'), findsAtLeastNWidgets(1));
      expect(find.text('Decrypt'), findsAtLeastNWidgets(1));
      expect(find.text('Key (hex)'), findsOneWidget);
      expect(find.text('Nonce (hex)'), findsOneWidget);
      expect(find.text('AAD'), findsOneWidget);
      expect(find.text('Plaintext'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Ciphertext (hex)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ciphertext (hex)'), findsOneWidget);
      expect(find.text('Tag (hex)'), findsAtLeastNWidgets(1));
      expect(find.textContaining('AES-256-GCM'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: FlacMetadataScreen()));
      expect(find.text('FLAC Metadata Inspector'), findsAtLeastNWidgets(1));
      expect(find.text('FLAC Base64'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('FLAC summary'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('FLAC summary'), findsOneWidget);
      expect(find.textContaining('44100 Hz'), findsAtLeastNWidgets(1));
      await tester.scrollUntilVisible(
        find.text('Vorbis comments'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Vorbis comments'), findsOneWidget);
      expect(find.textContaining('TITLE=Dexor Demo'), findsAtLeastNWidgets(1));
      await tester.scrollUntilVisible(
        find.text('Pictures (1)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Pictures (1)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Metadata blocks (4)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Metadata blocks (4)'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: XmlYamlScreen()));
      expect(find.text('XML ↔ YAML Converter'), findsAtLeastNWidgets(1));
      expect(find.text('XML → YAML'), findsAtLeastNWidgets(1));
      expect(find.text('YAML → XML'), findsAtLeastNWidgets(1));
      expect(find.text('XML input'), findsOneWidget);
      expect(find.text('Attribute prefix'), findsOneWidget);
      expect(find.text('Text key'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('YAML output'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('YAML output'), findsOneWidget);
      expect(find.textContaining('catalog:'), findsAtLeastNWidgets(1));
      expect(find.textContaining('bk101'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: Asn1DerScreen()));
      expect(find.text('ASN.1 DER Inspector'), findsAtLeastNWidgets(1));
      expect(find.text('Hex'), findsAtLeastNWidgets(1));
      expect(find.text('Base64'), findsAtLeastNWidgets(1));
      expect(find.text('DER input (Hex)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('ASN.1 tree'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('ASN.1 tree'), findsOneWidget);
      expect(find.textContaining('SEQUENCE [73] @0'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining('INTEGER [4] = 123456789 @2'),
        findsAtLeastNWidgets(1),
      );
      expect(find.textContaining('rsaEncryption'), findsAtLeastNWidgets(1));

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(const MaterialApp(home: GifInspectorScreen()));
      expect(find.text('GIF Frame Inspector'), findsAtLeastNWidgets(1));
      expect(find.text('GIF Base64'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('GIF summary'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('GIF summary'), findsOneWidget);
      expect(
        find.textContaining('GIF89a · 4×4 · 2 frame(s) · 300 ms'),
        findsAtLeastNWidgets(1),
      );
      await tester.scrollUntilVisible(
        find.text('Frames (2)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Frames (2)'), findsOneWidget);
      expect(find.textContaining('Frame 1 · 4×4'), findsAtLeastNWidgets(1));
      await tester.scrollUntilVisible(
        find.text('Applications (1)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Applications (1)'), findsOneWidget);
      expect(find.textContaining('NETSCAPE 2.0'), findsAtLeastNWidgets(1));
    },
  );

  testWidgets('Additional tool screens render and convert content', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: BcryptHasherScreen()));
    expect(find.text('Bcrypt Password Hasher'), findsAtLeastNWidgets(1));
    expect(find.text('Hash password'), findsOneWidget);
    expect(find.text('Salt (optional)'), findsOneWidget);
    expect(find.textContaining('Cost: 10'), findsAtLeastNWidgets(1));
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();
    expect(find.text('Bcrypt hash'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Verify password'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Verify password'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Verification result'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('MATCH — password matches the bcrypt hash'),
      findsAtLeastNWidgets(1),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: RssAtomScreen()));
    expect(find.text('RSS ↔ Atom Converter'), findsAtLeastNWidgets(1));
    expect(find.text('Source RSS XML'), findsOneWidget);
    await tester.tap(find.text('Atom → RSS'));
    await tester.pump();
    expect(find.text('Source Atom XML'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('This is an RSS feed'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('This is an RSS feed'), findsAtLeastNWidgets(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: RssAtomScreen()));
    await tester.scrollUntilVisible(
      find.text('Atom output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('<feed xmlns="http://www.w3.org/2005/Atom"'),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('Dexor Notes'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: LzwScreen()));
    expect(find.text('LZW Compressor & Decompressor'), findsAtLeastNWidgets(1));
    expect(find.text('Compress'), findsOneWidget);
    expect(find.text('Decompress'), findsOneWidget);
    expect(find.textContaining('of original'), findsAtLeastNWidgets(1));
    await tester.tap(find.text('Decompress'));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Decompressed text'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('TOBEORNOTTOBEORTOBEORNOT'),
      findsAtLeastNWidgets(1),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: Mp4InspectorScreen()));
    expect(find.text('MP4 / M4A Atom Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('MP4 / M4A Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Movie summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Major brand: isom'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Tracks: 2'), findsAtLeastNWidgets(1));
    expect(find.textContaining('mp4a'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Atom tree'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Atom tree'), findsOneWidget);
    expect(find.textContaining('ftyp @0 (32 bytes)'), findsAtLeastNWidgets(1));
    expect(
      find.textContaining('trak @148 (260 bytes)'),
      findsAtLeastNWidgets(1),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: LrcLyricsScreen()));
    expect(find.text('LRC Lyrics Converter'), findsAtLeastNWidgets(1));
    expect(find.text('LRC → SRT'), findsAtLeastNWidgets(1));
    expect(find.text('LRC → Text'), findsAtLeastNWidgets(1));
    expect(find.text('SRT → LRC'), findsAtLeastNWidgets(1));
    expect(find.text('LRC lyrics input'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('SRT output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('00:00:00,500 --> 00:00:03,250'),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('Hello from LRC'), findsAtLeastNWidgets(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: LrcLyricsScreen()));
    await tester.tap(find.text('SRT → LRC'));
    await tester.pump();
    expect(find.text('SRT subtitles input'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('LRC output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('[00:00.50]First subtitle line'),
      findsAtLeastNWidgets(1),
    );
  });

  testWidgets('Huffman, ASS/SRT, WebP, ADTS, and TAR screens work', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: HuffmanScreen()));
    expect(
      find.text('Huffman Coding Compressor & Decompressor'),
      findsAtLeastNWidgets(1),
    );
    expect(find.text('Compress'), findsOneWidget);
    expect(find.text('Decompress'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Huffman Base64'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('of original'), findsAtLeastNWidgets(1));
    expect(find.textContaining('SEZNMQ'), findsAtLeastNWidgets(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: HuffmanScreen()));
    await tester.tap(find.text('Decompress'));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Decompressed text'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('Huffman coding works offline.'),
      findsAtLeastNWidgets(1),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: AssSrtScreen()));
    expect(find.text('ASS ↔ SRT Subtitle Converter'), findsAtLeastNWidgets(1));
    expect(find.text('ASS / SSA input'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('SRT output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('00:00:00,500 --> 00:00:03,000'),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('Hello from ASS'), findsAtLeastNWidgets(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: AssSrtScreen()));
    await tester.tap(find.text('SRT → ASS'));
    await tester.pump();
    expect(find.text('SRT input'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('ASS output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining(r'Dialogue: 0,0:00:00.50,0:00:03.00'),
      findsAtLeastNWidgets(1),
    );
    expect(
      find.textContaining(r'First line\Ncontinued'),
      findsAtLeastNWidgets(1),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: WebpInspectorScreen()));
    expect(find.text('WebP RIFF Chunk Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('WebP Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('WebP summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Extended (VP8X)'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Canvas: 320x240'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Chunks (6)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Chunks (6)'), findsOneWidget);
    expect(find.textContaining('#1 VP8X @12'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: AdtsInspectorScreen()));
    expect(find.text('ADTS AAC Frame Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('ADTS Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('ADTS summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('MPEG-4 AAC-LC'), findsAtLeastNWidgets(1));
    expect(find.textContaining('44100 Hz'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Stereo'), findsAtLeastNWidgets(1));
    expect(
      find.textContaining('ID3v2 skipped: 20 bytes'),
      findsAtLeastNWidgets(1),
    );
    await tester.scrollUntilVisible(
      find.text('Frames (3)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Frames (3)'), findsOneWidget);
    expect(find.textContaining('#1 @20 · 14 bytes'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: TarInspectorScreen()));
    expect(find.text('TAR Archive Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('TAR Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('TAR summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Entries: 2'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Regular files: 1'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Directories: 1'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Entries (2)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Entries (2)'), findsOneWidget);
    expect(find.textContaining('hello.txt'), findsAtLeastNWidgets(1));
    expect(find.textContaining('docs/'), findsAtLeastNWidgets(1));
  });

  testWidgets('X25519, Ogg, TIFF, ZIP, and front matter screens work', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: X25519Screen()));
    expect(find.text('X25519 Key Exchange'), findsAtLeastNWidgets(1));
    expect(find.text('Private scalar (hex)'), findsOneWidget);
    expect(find.text('Peer public key (hex)'), findsOneWidget);
    expect(find.text('Generate random scalar'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('X25519 output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining(
        '8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a',
      ),
      findsAtLeastNWidgets(1),
    );
    expect(
      find.textContaining(
        '4a5d9d5ba4ce2de1728e3bf480350f25e07e21c947d19e3376f09b3c1e161742',
      ),
      findsAtLeastNWidgets(1),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: OggInspectorScreen()));
    expect(find.text('Ogg Container Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('Ogg Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ogg summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Opus'), findsAtLeastNWidgets(1));
    expect(find.textContaining('2 ch'), findsAtLeastNWidgets(1));
    expect(find.textContaining('48000 Hz'), findsAtLeastNWidgets(1));
    expect(find.textContaining('pre-skip 312'), findsAtLeastNWidgets(1));
    expect(find.textContaining('duration 1.000 s'), findsAtLeastNWidgets(1));
    expect(find.textContaining('TITLE=Dexor Demo'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Pages (3)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Pages (3)'), findsOneWidget);
    expect(find.textContaining('#1 @0 · 47 bytes'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: TiffInspectorScreen()));
    expect(find.text('TIFF IFD Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('TIFF Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('TIFF summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Little-endian (II)'), findsAtLeastNWidgets(1));
    expect(find.textContaining('640x480'), findsAtLeastNWidgets(1));
    expect(find.textContaining('RGB'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Uncompressed'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Dexor TIFF sample'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('IFDs (2)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('IFDs (2)'), findsOneWidget);
    expect(
      find.textContaining('Tag 256 ImageWidth · LONG ×1 · 640'),
      findsAtLeastNWidgets(1),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: ZipInspectorScreen()));
    expect(find.text('ZIP Archive Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('ZIP Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('ZIP summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Entries: 4'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Files: 3'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Directories: 1'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Dexor ZIP sample'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Entries (4)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Entries (4)'), findsOneWidget);
    expect(find.textContaining('hello.txt'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Deflated'), findsAtLeastNWidgets(1));
    expect(find.textContaining('docs/notes.txt'), findsAtLeastNWidgets(1));
    expect(find.textContaining('café.txt'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: FrontMatterScreen()));
    expect(
      find.text('Markdown Front Matter Converter'),
      findsAtLeastNWidgets(1),
    );
    expect(find.text('Markdown input'), findsOneWidget);
    expect(find.text('TOML front matter'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('TOML front matter'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('+++'), findsAtLeastNWidgets(1));
    expect(
      find.textContaining('title = "Dexor Release Notes"'),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('# Batch 21'), findsAtLeastNWidgets(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: FrontMatterScreen()));
    await tester.tap(find.text('Strip'));
    await tester.pump();
    expect(find.text('Markdown body'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Markdown body'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('This body stays untouched.'),
      findsAtLeastNWidgets(1),
    );
  });
  testWidgets('ELF, PE, Java class, SQLite, and ICO screens work', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: ElfInspectorScreen()));
    expect(find.text('ELF Binary Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('ELF Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('ELF summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('ELF64'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Relocatable file'), findsAtLeastNWidgets(1));
    expect(find.textContaining('x86-64'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Sections: 13'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Symbols: 6'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Sections (13)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sections (13)'), findsOneWidget);
    expect(find.textContaining('#1 .text'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Symbols (6)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Symbols (6)'), findsOneWidget);
    expect(find.textContaining('add · FUNC'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: PeInspectorScreen()));
    expect(find.text('PE Executable Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('PE Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('PE summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('PE32+'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Windows console'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Sections (2)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sections (2)'), findsOneWidget);
    expect(find.textContaining('#0 .text'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Data directories (3)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Data directories (3)'), findsOneWidget);
    expect(find.textContaining('Import Table'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      const MaterialApp(home: JavaClassInspectorScreen()),
    );
    expect(find.text('Java Class File Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('Java class Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Java class summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Java 17'), findsAtLeastNWidgets(1));
    expect(find.textContaining('demo/Sample'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Interfaces (2)'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Source: Sample.java'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Fields (2)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('ANSWER : I'), findsAtLeastNWidgets(1));
    expect(find.textContaining('ConstantValue 42'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Methods (4)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Methods (4)'), findsOneWidget);
    expect(
      find.textContaining('greet : (I)Ljava/lang/String;'),
      findsAtLeastNWidgets(1),
    );
    await tester.scrollUntilVisible(
      find.textContaining('Constant pool ('),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Methodref'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: SqliteInspectorScreen()));
    expect(find.text('SQLite Database Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('SQLite Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('SQLite summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('SQLite 3.45.1'), findsAtLeastNWidgets(1));
    expect(find.textContaining('page size 512 B'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Encoding: UTF-8'), findsAtLeastNWidgets(1));
    expect(
      find.textContaining('Application ID 0x44455852 (DEXR)'),
      findsAtLeastNWidgets(1),
    );
    await tester.scrollUntilVisible(
      find.text('Schema (4)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Schema (4)'), findsOneWidget);
    expect(find.textContaining('CREATE TABLE users'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Pages (5)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Pages (5)'), findsOneWidget);
    expect(find.textContaining('#1 Table interior'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: IcoInspectorScreen()));
    expect(find.text('ICO / CUR Icon Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('ICO / CUR Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Icon summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('Icon (ICO) · 2 image(s)'),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('Largest: #1 16x16'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Images (2)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Images (2)'), findsOneWidget);
    expect(find.textContaining('#1 16x16 · PNG'), findsAtLeastNWidgets(1));
    expect(find.textContaining('#2 8x8 · DIB'), findsAtLeastNWidgets(1));
  });

  testWidgets('Mach-O, WASM, BMP, MIME email, and SM4 screens work', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: MachOInspectorScreen()));
    expect(find.text('Mach-O Binary Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('Mach-O Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Mach-O summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Mach-O 64-bit'), findsAtLeastNWidgets(1));
    expect(find.textContaining('x86-64'), findsAtLeastNWidgets(1));
    expect(find.textContaining('MH_EXECUTE'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Segments: 2'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Sections: 2'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Symbols: 2'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Segments (2)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('__TEXT'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Sections (2)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('__TEXT,__text'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Load commands (7)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('LC_LOAD_DYLIB'), findsAtLeastNWidgets(1));
    expect(find.textContaining('libSystem.B.dylib'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Symbols (2)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('_main'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: WasmInspectorScreen()));
    expect(find.text('WebAssembly Module Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('WASM Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('WASM summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('WebAssembly binary version 1'),
      findsAtLeastNWidgets(1),
    );
    expect(
      find.textContaining('Functions: 2 defined'),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('Exports: 2'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Types (2)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('(i32, i32) -> i32'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Imports (1)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('env.log'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Exports (2)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('add · func [1]'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Sections (10)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('name "dexor"'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Code (2)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('7 B body'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Data (1)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('"hello"'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: BmpInspectorScreen()));
    expect(find.text('BMP Image Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('BMP Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('BMP summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('4x3 · 24-bit · bottom-up · BI_RGB'),
      findsAtLeastNWidgets(1),
    );
    expect(
      find.textContaining('BITMAPINFOHEADER (40 B)'),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('Pixel data @54'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Bitmap layout'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('row stride 12 B'), findsAtLeastNWidgets(1));
    expect(
      find.textContaining('expected pixels 36 B'),
      findsAtLeastNWidgets(1),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: MimeEmailParserScreen()));
    expect(find.text('MIME Email Parser'), findsAtLeastNWidgets(1));
    expect(find.text('Email source'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Email summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('Subject: Dexor Mail Sample'),
      findsAtLeastNWidgets(1),
    );
    expect(
      find.textContaining('Content-Type: multipart/mixed'),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('Parts: 3'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Attachments: 1'), findsAtLeastNWidgets(1));
    expect(find.textContaining('HTML body: yes'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Parts (3)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('1.1 · text/plain'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Hello Dexor!'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Attachments (1)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('report.bin · application/octet-stream'),
      findsAtLeastNWidgets(1),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: Sm4CipherScreen()));
    expect(find.text('SM4 Block Cipher'), findsAtLeastNWidgets(1));
    expect(find.text('SM4 key (hex)'), findsOneWidget);
    expect(find.text('Plaintext'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('SM4 output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('72cd7e69238be5096e376f1a569ee56d'),
      findsAtLeastNWidgets(1),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: Sm4CipherScreen()));
    await tester.tap(find.text('Decrypt'));
    await tester.pump();
    expect(find.text('Ciphertext (hex)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('SM4 output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Dexor SM4 demo'), findsAtLeastNWidgets(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: Sm4CipherScreen()));
    await tester.tap(find.text('CBC'));
    await tester.pump();
    expect(find.text('IV (hex)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('SM4 output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('78197e4f35214eb251dc61e4758f7777'),
      findsAtLeastNWidgets(1),
    );
  });

  testWidgets('DEX, JPEG, SM3, BSON, and PSD screens work', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: DexInspectorScreen()));
    expect(find.text('DEX File Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('DEX Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('DEX summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('DEX 035'), findsAtLeastNWidgets(1));
    expect(
      find.textContaining('checksum 0xad199782 (valid)'),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('Strings: 21'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Classes: 1'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Classes (1)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('demo.Sample'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Field ANSWER'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Method greet'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Method IDs (8)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('demo.Sample.greet'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Map items (14)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('CLASS_DEF_ITEM'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: JpegInspectorScreen()));
    expect(find.text('JPEG Segment Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('JPEG Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('JPEG summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('16x8'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Baseline DCT'), findsAtLeastNWidgets(1));
    expect(find.textContaining('JFIF: yes'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Exif: yes'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Comments: 1'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('JPEG details'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('Components: #1 id 1 1x1 q0'),
      findsAtLeastNWidgets(1),
    );
    expect(
      find.textContaining('Quantization tables: 2'),
      findsAtLeastNWidgets(1),
    );
    await tester.scrollUntilVisible(
      find.text('Segments (9)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Exif'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Dexor JPEG sample'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: Sm3HashScreen()));
    expect(find.text('SM3 Hash'), findsAtLeastNWidgets(1));
    expect(find.text('Text input'), findsOneWidget);
    expect(find.text('HMAC key (optional)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('SM3 output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining(
        '66c7f0f462eeedd9d1f2d46bdc10e4e24167c4875cf2f7a2297da02b8f4ba8e0',
      ),
      findsAtLeastNWidgets(1),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: Sm3HashScreen()));
    await tester.enterText(find.byType(TextField).at(0), 'Dexor SM3 hash');
    await tester.enterText(find.byType(TextField).at(1), 'secret key');
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('SM3 output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining(
        '012db194ca393cb56707d3fed647c88bafb7df6d9035ba5fa35ef62db9079d7b',
      ),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('HMAC-SM3'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: BsonCodecScreen()));
    expect(find.text('BSON Encoder/Decoder'), findsAtLeastNWidgets(1));
    expect(find.text('JSON input'), findsOneWidget);
    expect(find.text('BSON hex output'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('BSON hex output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('8a000000026e616d6500060000004465786f72'),
      findsAtLeastNWidgets(1),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: BsonCodecScreen()));
    await tester.tap(find.text('Decode'));
    await tester.pump();
    expect(find.text('BSON hex input'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('JSON output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('"name": "Dexor"'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: PsdInspectorScreen()));
    expect(find.text('PSD Header Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('PSD Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('PSD summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('PSD (version 1)'), findsAtLeastNWidgets(1));
    expect(find.textContaining('4x3'), findsAtLeastNWidgets(1));
    expect(find.textContaining('RGB (3)'), findsAtLeastNWidgets(1));
    expect(
      find.textContaining('Compression: Raw (0)'),
      findsAtLeastNWidgets(1),
    );
    await tester.scrollUntilVisible(
      find.text('PSD details'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Signature: 8BPS'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Image resources (1)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Resolution Info'), findsAtLeastNWidgets(1));
    expect(find.textContaining('72.00 px/in'), findsAtLeastNWidgets(1));
  });

  testWidgets('AXML, OLE2, MBOX, Fernet, and ICNS screens work', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: AxmlInspectorScreen()));
    expect(find.text('AXML Binary XML Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('AXML Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('AXML summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('Android Binary XML (AXML)'),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('Elements: 7'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Elements (7)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('android:versionCode(0x0101021b)=7'),
      findsAtLeastNWidgets(1),
    );
    await tester.scrollUntilVisible(
      find.text('String pool (28)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('uses-permission'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: CfbInspectorScreen()));
    expect(find.text('OLE2 Compound File Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('CFB Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('CFB summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('Compound File Binary v3.62'),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('4 entries'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Directory entries (4)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Root Entry'), findsAtLeastNWidgets(1));
    expect(find.textContaining('BigStream'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Streams (3)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('MiniFAT'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: MboxMailboxScreen()));
    expect(find.text('MBOX Mailbox Analyzer'), findsAtLeastNWidgets(1));
    expect(find.text('MBOX source'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Mailbox summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('Mailbox: 2 message(s)'),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('Second message'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Messages (2)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('First mailbox message'),
      findsAtLeastNWidgets(1),
    );
    await tester.scrollUntilVisible(
      find.text('Attachments (1)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('data.bin'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: FernetScreen()));
    expect(find.text('Fernet Encryption'), findsAtLeastNWidgets(1));
    expect(find.text('Fernet key'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Fernet output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Encrypt · token'), findsAtLeastNWidgets(1));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: FernetScreen()));
    await tester.tap(find.text('Decrypt'));
    await tester.pump();
    expect(find.text('Fernet token'), findsOneWidget);
    expect(find.text('TTL (seconds, optional)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Fernet output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Dexor Fernet demo'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Decrypt · plaintext'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: IcnsInspectorScreen()));
    expect(find.text('ICNS Icon Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('ICNS Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('ICNS summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Apple ICNS'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Largest: #2 icp5'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Entries (2)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('32 x 32 · 1x · PNG'), findsAtLeastNWidgets(1));
  });

  testWidgets('Plist, PCAP, NBT, QOI, and TGA screens work', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: BplistInspectorScreen()));
    expect(find.text('Binary Plist Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('Binary plist Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Plist summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('bplist00'), findsAtLeastNWidgets(1));
    expect(
      find.textContaining('Root: dictionary (9 keys)'),
      findsAtLeastNWidgets(1),
    );
    await tester.scrollUntilVisible(
      find.text('Plist JSON'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('"name": "Dexor"'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: PcapInspectorScreen()));
    expect(find.text('PCAP Capture Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('PCAP Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('PCAP summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Classic PCAP'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Packets: 4'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('Packets (4)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('DNS query id=0x1a2b example.com A'),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('TCP'), findsAtLeastNWidgets(1));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: NbtInspectorScreen()));
    expect(find.text('NBT Binary Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('NBT Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('NBT summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('NBT root "root" (Compound)'),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('Tags: 18'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('NBT tree (18)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('nested: Compound (2)'),
      findsAtLeastNWidgets(1),
    );
    await tester.scrollUntilVisible(
      find.text('SNBT output'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('bytes: [B; 1b, 2b, -1b]'),
      findsAtLeastNWidgets(1),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: QoiInspectorScreen()));
    expect(find.text('QOI Image Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('QOI Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('QOI summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('Quite OK Image (QOI)'),
      findsAtLeastNWidgets(1),
    );
    expect(find.textContaining('4 x 2'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('QOI operations (6)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('RUN ops: 1 (3 pixels)'),
      findsAtLeastNWidgets(1),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: TgaInspectorScreen()));
    expect(find.text('TGA Image Inspector'), findsAtLeastNWidgets(1));
    expect(find.text('TGA Base64'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('TGA summary'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Truevision TGA'), findsAtLeastNWidgets(1));
    expect(find.textContaining('RLE color-mapped'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Color map: present'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(
      find.text('TGA details'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('RLE packets 2'), findsAtLeastNWidgets(1));
  });

  testWidgets('Implemented tool screens keep registry title consistency', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const DevToolsHubApp());
    final homeContext = tester.element(find.text('Dexor'));

    final entriesToVerify = ToolRegistry.all
        .where(
          (entry) =>
              !entry.route.startsWith('/pdf/') || entry.route == '/pdf/scan',
        )
        .toList(growable: false);
    for (final entry in entriesToVerify) {
      Navigator.of(homeContext).pushNamed(entry.route);
      await tester.pumpAndSettle();
      expect(find.text(entry.name), findsAtLeastNWidgets(1));
      Navigator.of(homeContext).pop();
      await tester.pumpAndSettle();
    }
  });
}
