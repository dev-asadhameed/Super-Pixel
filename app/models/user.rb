class User < ApplicationRecord
  belongs_to :account, optional: true
  has_many :sessions, dependent: :destroy

  has_secure_password

  enum :role, { member: "member", account_admin: "account_admin", super_admin: "super_admin" }, default: "member"

  normalizes :email_address, with: ->(email) { email.strip.downcase }

  validates :name, presence: true, length: { maximum: 100 }
  validates :email_address, presence: true, uniqueness: true, length: { maximum: 254 }
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :account, presence: true, unless: :super_admin?
  validates :account, absence: true, if: :super_admin?
end
