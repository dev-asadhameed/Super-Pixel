module Admin
  class BaseController < ApplicationController
    allow_roles :super_admin
  end
end
