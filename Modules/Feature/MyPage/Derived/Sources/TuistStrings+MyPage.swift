// swiftlint:disable:this file_name
// swiftlint:disable all
// swift-format-ignore-file
// swiftformat:disable all
// Generated using tuist — https://github.com/tuist/tuist

import Foundation

// swiftlint:disable superfluous_disable_command file_length implicit_return

// MARK: - Strings

// swiftlint:disable explicit_type_interface function_parameter_count identifier_name line_length
// swiftlint:disable nesting type_body_length type_name
public enum MyPageStrings: Sendable {

  public enum EditNickname: Sendable {
    /// 닉네임 변경
    public static let edit = MyPageStrings.tr("Localization", "edit_nickname.edit")
    /// 닉네임이 변경되었습니다😄
    public static let successEdit = MyPageStrings.tr("Localization", "edit_nickname.success_edit")
    /// 닉네임 수정
    public static let title = MyPageStrings.tr("Localization", "edit_nickname.title")
    /// 중복된 이름이에요!
    public static let warning = MyPageStrings.tr("Localization", "edit_nickname.warning")

    public enum Description: Sendable {
      /// 로 바꿀래요
      public static let bottom = MyPageStrings.tr("Localization", "edit_nickname.description.bottom")
      /// 닉네임
      public static let top = MyPageStrings.tr("Localization", "edit_nickname.description.top")
    }
  }

  public enum Faq: Sendable {
    /// 어떤점이 궁금하셨나요?
    public static let title = MyPageStrings.tr("Localization", "faq.title")
  }

  public enum InterestArea: Sendable {
    /// 모든 간식
    public static let allSnacks = MyPageStrings.tr("Localization", "interest_area.all_snacks")
    /// %@ 근처
    public static func near(_ p1: Any) -> String {
      return MyPageStrings.tr("Localization", "interest_area.near",String(describing: p1))
    }
    /// 간식 %d종
    public static func snackCount(_ p1: Int) -> String {
      return MyPageStrings.tr("Localization", "interest_area.snack_count",p1)
    }
  }

  public enum InterestAreaAlert: Sendable {
    /// 고른 위치에서 %@ 안에 새 가게가 생기면 알려 드려요
    public static func description(_ p1: Any) -> String {
      return MyPageStrings.tr("Localization", "interest_area_alert.description",String(describing: p1))
    }
    /// 이 근처 새 가게 알림 받기
    public static let title = MyPageStrings.tr("Localization", "interest_area_alert.title")

    public enum Button: Sendable {
      /// 알림 받기
      public static let receive = MyPageStrings.tr("Localization", "interest_area_alert.button.receive")
      /// 저장하기
      public static let save = MyPageStrings.tr("Localization", "interest_area_alert.button.save")
      /// 로그인하고 알림 받기
      public static let signin = MyPageStrings.tr("Localization", "interest_area_alert.button.signin")
      /// 알림 켜고 받기
      public static let turnOnPush = MyPageStrings.tr("Localization", "interest_area_alert.button.turn_on_push")
    }

    public enum Location: Sendable {
      /// 위치 바꾸기
      public static let change = MyPageStrings.tr("Localization", "interest_area_alert.location.change")
      /// 위치
      public static let title = MyPageStrings.tr("Localization", "interest_area_alert.location.title")
    }

    public enum Notice: Sendable {
    
      public enum Push: Sendable {
        /// 알림 켜기
        public static let action = MyPageStrings.tr("Localization", "interest_area_alert.notice.push.action")
        /// 휴대폰 알림이 꺼져 있어요. 알림을 켜야 새 가게 소식을 받을 수 있어요
        public static let description = MyPageStrings.tr("Localization", "interest_area_alert.notice.push.description")
      }

      public enum SameArea: Sendable {
        /// 저장하면 기존 설정이 지금 고른 내용으로 바뀌어요
        public static let description = MyPageStrings.tr("Localization", "interest_area_alert.notice.same_area.description")
        /// 이미 %@에 등록한 알림이 있어요
        public static func title(_ p1: Any) -> String {
          return MyPageStrings.tr("Localization", "interest_area_alert.notice.same_area.title",String(describing: p1))
        }
      }

      public enum Signin: Sendable {
        /// 고른 위치·간식·범위는 로그인한 뒤에도 그대로 남아요
        public static let description = MyPageStrings.tr("Localization", "interest_area_alert.notice.signin.description")
        /// 로그인하면 알림을 받을 수 있어요
        public static let title = MyPageStrings.tr("Localization", "interest_area_alert.notice.signin.title")
      }
    }

    public enum Radius: Sendable {
      /// %@ · 걸어서 %d분
      public static func option(_ p1: Any, _ p2: Int) -> String {
        return MyPageStrings.tr("Localization", "interest_area_alert.radius.option",String(describing: p1), p2)
      }
      /// 범위
      public static let title = MyPageStrings.tr("Localization", "interest_area_alert.radius.title")
    }

    public enum Snack: Sendable {
      /// 더보기
      public static let more = MyPageStrings.tr("Localization", "interest_area_alert.snack.more")
      /// 간식
      public static let title = MyPageStrings.tr("Localization", "interest_area_alert.snack.title")
    }
  }

  public enum InterestAreaList: Sendable {
    /// %d개
    public static func count(_ p1: Int) -> String {
      return MyPageStrings.tr("Localization", "interest_area_list.count",p1)
    }
    /// %d+개
    public static func countMore(_ p1: Int) -> String {
      return MyPageStrings.tr("Localization", "interest_area_list.count_more",p1)
    }
    /// 삭제
    public static let delete = MyPageStrings.tr("Localization", "interest_area_list.delete")
    /// 내 위치를 따라가지 않고, 고른 위치만 저장해요
    public static let footer = MyPageStrings.tr("Localization", "interest_area_list.footer")
    /// 관심 지역 알림
    public static let title = MyPageStrings.tr("Localization", "interest_area_list.title")

    public enum Empty: Sendable {
      /// 홈의 가게 목록에서 새 가게 알림을 신청할 수 있어요
      public static let description = MyPageStrings.tr("Localization", "interest_area_list.empty.description")
      /// 아직 알림 받는 곳이 없어요
      public static let title = MyPageStrings.tr("Localization", "interest_area_list.empty.title")
    }

    public enum Header: Sendable {
      /// 고른 위치 근처에 새 가게가 생기면 알려 드려요
      public static let description = MyPageStrings.tr("Localization", "interest_area_list.header.description")
      /// 알림 받는 곳
      public static let title = MyPageStrings.tr("Localization", "interest_area_list.header.title")
    }

    public enum Item: Sendable {
      /// %@ · 반경 %@
      public static func title(_ p1: Any, _ p2: Any) -> String {
        return MyPageStrings.tr("Localization", "interest_area_list.item.title",String(describing: p1), String(describing: p2))
      }
    }
  }

  public enum Qna: Sendable {
    /// FAQ
    public static let faq = MyPageStrings.tr("Localization", "qna.faq")
    /// 1:1 문의
    public static let inquiry = MyPageStrings.tr("Localization", "qna.inquiry")
    /// 문의사항
    public static let title = MyPageStrings.tr("Localization", "qna.title")
  }

  public enum Setting: Sendable {
    /// 회원 정보
    public static let accountInfo = MyPageStrings.tr("Localization", "setting.account_info")
    /// 이용 약관
    public static let agreement = MyPageStrings.tr("Localization", "setting.agreement")
    /// 애플 계정 회원
    public static let appleUser = MyPageStrings.tr("Localization", "setting.apple_user")
    /// 구글 계정 회원
    public static let googleUser = MyPageStrings.tr("Localization", "setting.google_user")
    /// 관심 지역 알림
    public static let interestArea = MyPageStrings.tr("Localization", "setting.interest_area")
    /// 카카오 계정 회원
    public static let kakaoUser = MyPageStrings.tr("Localization", "setting.kakao_user")
    /// 로그아웃
    public static let logout = MyPageStrings.tr("Localization", "setting.logout")
    /// 문의하기
    public static let qna = MyPageStrings.tr("Localization", "setting.qna")
    /// 회원탈퇴
    public static let signout = MyPageStrings.tr("Localization", "setting.signout")
    /// 가슴속 3천원 팀원 소개
    public static let teamInfo = MyPageStrings.tr("Localization", "setting.team_info")
    /// 설정
    public static let title = MyPageStrings.tr("Localization", "setting.title")

    public enum ActivityNotification: Sendable {
      /// 내 활동과 관련된 새로운 소식을 알려드려요.
      public static let description = MyPageStrings.tr("Localization", "setting.activity_notification.description")
      /// 서비스 및 활동 알림 수신 거부되었습니다 🙇‍♀️
      public static let off = MyPageStrings.tr("Localization", "setting.activity_notification.off")
      /// 서비스 및 활동 알림 수신 동의되었습니다 👍
      public static let on = MyPageStrings.tr("Localization", "setting.activity_notification.on")
      /// 서비스 및 활동 알림
      public static let title = MyPageStrings.tr("Localization", "setting.activity_notification.title")
    }

    public enum Ad: Sendable {
    
      public enum Boss: Sendable {
        /// 가슴속 3천원 사장님앱 다운받기
        public static let description = MyPageStrings.tr("Localization", "setting.ad.boss.description")
        /// 직접 사장님 직영점을 운영하고 싶다면?
        public static let title = MyPageStrings.tr("Localization", "setting.ad.boss.title")
      }

      public enum Normal: Sendable {
        /// 광고소개서 보러 가기
        public static let description = MyPageStrings.tr("Localization", "setting.ad.normal.description")
        /// 가슴속 3천원 앱에 광고하고 싶다면?
        public static let title = MyPageStrings.tr("Localization", "setting.ad.normal.title")
      }
    }

    public enum Alert: Sendable {
    
      public enum Logout: Sendable {
        /// 로그아웃 하시겠습니까?
        public static let title = MyPageStrings.tr("Localization", "setting.alert.logout.title")
      }

      public enum Signout: Sendable {
        /// 회원탈퇴 이후에 제보했던 가게와 작성한 댓글을 더이상 볼 수 없어요.\n정말로 탈퇴하시겠어요?
        public static let message = MyPageStrings.tr("Localization", "setting.alert.signout.message")
        /// 회원탈퇴
        public static let title = MyPageStrings.tr("Localization", "setting.alert.signout.title")
      }
    }

    public enum MarketingNotification: Sendable {
      /// 놓치기 아쉬운 혜택과 이벤트 소식을 알려드려요.
      public static let description = MyPageStrings.tr("Localization", "setting.marketing_notification.description")
      /// 혜택 및 이벤트 광고 알림 수신 거부되었습니다 🙇‍♀️
      public static let off = MyPageStrings.tr("Localization", "setting.marketing_notification.off")
      /// 혜택 및 이벤트 광고 알림 수신 동의되었습니다 👍
      public static let on = MyPageStrings.tr("Localization", "setting.marketing_notification.on")
      /// 혜택 및 이벤트 광고 알림
      public static let title = MyPageStrings.tr("Localization", "setting.marketing_notification.title")
    }
  }

  public enum TeamInfo: Sendable {
    /// 가슴속 3천원 인스타그램 바로가기
    public static let insta = MyPageStrings.tr("Localization", "team_info.insta")
    /// 팀원소개
    public static let title = MyPageStrings.tr("Localization", "team_info.title")
  }
}
// swiftlint:enable explicit_type_interface function_parameter_count identifier_name line_length
// swiftlint:enable nesting type_body_length type_name

// MARK: - Implementation Details

extension MyPageStrings {
  private static func tr(_ table: String, _ key: String, _ args: CVarArg...) -> String {
    let format = Bundle.module.localizedString(forKey: key, value: nil, table: table)
    return String(format: format, locale: Locale.current, arguments: args)
  }
}

// swiftlint:disable convenience_type
// swiftformat:enable all
// swiftlint:enable all
