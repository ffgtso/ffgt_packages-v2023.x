local mapped_email = require 'mapped_email'
local contact_info = require 'ffgt.contact'

return function(form, uci)
	local pkg_i18n = i18n 'ffgt-config-mode-wizard'
	local util = require 'gluon.util'

	local owner = uci:get_first("gluon-node-info", "owner")
	local contact = mapped_email.decode(owner and uci:get("gluon-node-info", owner, "contact"))
	local settings = string.format('<a href="/cgi-bin/config/admin/contact">%s</a>', pkg_i18n.translate('Contact'))

	if contact_info.validate(contact) then
		local text = pkg_i18n.translate("The recorded email address looks valid:")
			.. ' ' .. contact_info.link(contact) .. '.<br>'
			.. pkg_i18n.translatef('To change it, go to %s.', settings)
		form:section(Section, nil, text)
	else
		util.exec('touch /tmp/return2wizard.hack 2>/dev/null')
		local text = '<script> window.location.href = "/cgi-bin/config/admin/contact";</script>'
			.. pkg_i18n.translatef('CONTACT NOT SET. Please go to %s.', settings)
		form:section(Section, nil, '<CENTER><STRONG>' .. text .. '</STRONG></CENTER>')
	end

	return {'gluon-node-info'}
end
