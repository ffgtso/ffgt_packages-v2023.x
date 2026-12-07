include $(TOPDIR)/rules.mk

PKG_NAME:=4830-mapped-email
PKG_VERSION:=v2026.1
PKG_RELEASE:=3

include $(TOPDIR)/../package/gluon.mk

define Package/4830-mapped-email
  TITLE:=Create alias mapping
  DEPENDS:=+gluon-core
endef

define Package/4830-mapped-email/description
	Map contact addresses from Lua or with the mapped_email command
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
	$(CP) ./src/* $(PKG_BUILD_DIR)/
endef

define Package/4830-mapped-email/install
	$(Gluon/Build/Install)
	$(INSTALL_DIR) $(1)/usr/sbin
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/mapped_email $(1)/usr/sbin/mapped_email
endef

$(eval $(call BuildPackageGluon,4830-mapped-email))
