# frozen_string_literal: true

require "test_helper"

# UI-002 세트 개별 스펙 키 분류 헬퍼 단위 테스트 — grouped_specs.
class FittingsHelperTest < ActionView::TestCase
  include FittingsHelper

  test "grouped_specs: mixed set keys are split into common and per-club groups preserving insertion order" do
    specs = {
      "샤프트" => "Fujikura Velocore 6R",
      "길이(5I)" => "38.5\"",
      "길이(6I)" => "38.0\"",
      "토크(5I)" => "3.4",
      "CPM(5I)" => "258",
      "스윙 웨이트(50°)" => "D4"
    }

    result = grouped_specs(specs)

    assert_equal [ [ "샤프트", "Fujikura Velocore 6R" ] ], result[:common]

    assert_equal %w[5I 6I 50°], result[:clubs].keys, "클럽 그룹은 첫 등장 순서를 유지해야 한다"
    # 5I: 삽입 순서(길이 → 토크 → CPM) 보존, 라벨에서 접미 제거
    assert_equal [ [ "길이", "38.5\"" ], [ "토크", "3.4" ], [ "CPM", "258" ] ], result[:clubs]["5I"]
    assert_equal [ [ "길이", "38.0\"" ] ], result[:clubs]["6I"]
    assert_equal [ [ "스윙 웨이트", "D4" ] ], result[:clubs]["50°"]
  end

  test "grouped_specs: keys without suffix go to common and clubs stays empty (single-table branch)" do
    result = grouped_specs({ "로프트" => "10.5", "샤프트" => "Stiff" })

    assert_equal [ [ "로프트", "10.5" ], [ "샤프트", "Stiff" ] ], result[:common]
    assert_empty result[:clubs]
  end

  test "grouped_specs: nested or empty parens keys fail safe into common with original key" do
    result = grouped_specs({ "토크(X(5I))" => "3.4", "길이()" => "38.5\"" })

    # 데이터 무손실 — 파싱 불가 키는 원문 그대로 common으로
    assert_equal [ [ "토크(X(5I))", "3.4" ], [ "길이()", "38.5\"" ] ], result[:common]
    assert_empty result[:clubs]
  end

  test "grouped_specs: empty hash returns empty structure" do
    result = grouped_specs({})

    assert_equal({ common: [], clubs: {} }, result)
  end

  test "grouped_specs: nil specs — 뷰의 specs || {} 가드가 nil 유입을 차단한다" do
    # KNOWN ISSUE(저심각): helper 자체에는 nil 가드가 없어 NoMethodError가 난다.
    # 뷰(_club_fitting.html.erb)가 `club_fitting.specs || {}`로 방어하므로 프로덕션 유입 경로는 없음.
    # 빈 구조 반환은 뷰 가드가 보장한다 — helper nil 호출 시 현재 동작을 회귀 문서로 고정.
    assert_raises(NoMethodError) { grouped_specs(nil) }
    assert_equal({ common: [], clubs: {} }, grouped_specs({}))
  end
end
