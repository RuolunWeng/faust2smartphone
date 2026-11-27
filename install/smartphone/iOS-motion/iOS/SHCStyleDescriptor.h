#pragma once
#include <string>
#include <vector>
#include <set>
#include <cstdlib>
#include <cmath>
#include <cctype>
#include <sstream>
#include <locale>

struct SHCStyleOption { std::string label; double value; };
struct SHCStyleDescriptor {
    std::string kind;
    std::vector<SHCStyleOption> options;
    bool valid = false;
};

// Owned data only. Bounded parsing happens during UI creation, never audio work.
static inline SHCStyleDescriptor SHCParseStyle(const std::string& input)
{
    SHCStyleDescriptor result;
    if (input.size() > 65536) return result;
    size_t i = 0;
    auto spaces = [&]() { while (i < input.size() && std::isspace(static_cast<unsigned char>(input[i]))) ++i; };
    spaces();
    size_t start = i;
    while (i < input.size() && std::isalpha(static_cast<unsigned char>(input[i]))) ++i;
    result.kind = input.substr(start, i - start);
    spaces();
    if (result.kind == "led" || result.kind == "numerical" || result.kind == "knob") {
        result.valid = i == input.size();
        return result;
    }
    if (result.kind != "menu" && result.kind != "radio") return result;
    if (i == input.size() || input[i++] != '{') return result;
    std::set<double> values;
    std::set<std::string> labels;
    while (true) {
        spaces();
        if (i == input.size() || result.options.size() >= 128 || input[i++] != '\'') return result;
        std::string label;
        bool closed = false;
        while (i < input.size()) {
            char ch = input[i++];
            if (ch == '\'') { closed = true; break; }
            if (ch == '\\') {
                if (i == input.size() || (input[i] != '\\' && input[i] != '\'')) return result;
                ch = input[i++];
            }
            if (static_cast<unsigned char>(ch) < 32 || label.size() >= 256) return result;
            label += ch;
        }
        if (!closed || label.empty()) return result;
        spaces();
        if (i == input.size() || input[i++] != ':') return result;
        spaces();
        start = i;
        if (i < input.size() && (input[i] == '+' || input[i] == '-')) ++i;
        size_t digits = 0;
        while (i < input.size() && input[i] >= '0' && input[i] <= '9') { ++i; ++digits; }
        if (i < input.size() && input[i] == '.') {
            ++i;
            while (i < input.size() && input[i] >= '0' && input[i] <= '9') { ++i; ++digits; }
        }
        if (!digits) return result;
        if (i < input.size() && (input[i] == 'e' || input[i] == 'E')) {
            ++i;
            if (i < input.size() && (input[i] == '+' || input[i] == '-')) ++i;
            size_t exponent = i;
            while (i < input.size() && input[i] >= '0' && input[i] <= '9') ++i;
            if (i == exponent) return result;
        }
        std::string token = input.substr(start, i - start);
        std::istringstream number(token);
        number.imbue(std::locale::classic());
        double value = 0;
        number >> value;
        if (number.fail() || !number.eof() || !std::isfinite(value) || !values.insert(value).second || !labels.insert(label).second) return result;
        result.options.push_back({label, value});
        spaces();
        if (i == input.size()) return result;
        char delimiter = input[i++];
        if (delimiter == '}') break;
        if (delimiter != ';') return result;
    }
    spaces();
    result.valid = i == input.size();
    return result;
}

static inline bool SHCStyleFits(const SHCStyleDescriptor& style, const std::string& type)
{
    if (!style.valid) return false;
    if (style.kind == "led" || style.kind == "numerical")
        return type == "hbargraph" || type == "vbargraph";
    if (style.kind == "radio") return type == "hslider" || type == "vslider";
    return type == "hslider" || type == "vslider" || type == "nentry";
}

// DSP parameters use float: distinct source doubles must remain distinct there.
static inline bool SHCStyleOptionsFit(const SHCStyleDescriptor& style, double minimum, double maximum)
{
    if (!style.valid || style.options.empty() || !std::isfinite(minimum) ||
        !std::isfinite(maximum) || maximum <= minimum) return false;
    std::set<float> represented;
    for (const auto& option : style.options) {
        float value = static_cast<float>(option.value);
        if (!std::isfinite(value) || option.value < minimum || option.value > maximum ||
            !represented.insert(value).second) return false;
    }
    return true;
}
