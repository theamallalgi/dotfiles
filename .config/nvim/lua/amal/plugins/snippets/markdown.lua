local ls = require("luasnip")
local s = ls.snippet
local t = ls.text_node
local i = ls.insert_node

ls.add_snippets("markdown", {
	s(";t", {
		t("- [ ] "),
		i(1),
	}),

	s(";d", {
		t("- [x] "),
		i(1),
	}),

	s(";h", {
		t("## "),
		i(1),
	}),

	s(";hh", {
		t("### "),
		i(1),
	}),
})
