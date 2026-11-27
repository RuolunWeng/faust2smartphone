#include "SHCNumericValue.h"
#include "SHCStyleDescriptor.h"
#include "SHCControlGeometry.h"
#include "SHCMotionPose.h"
#include <iostream>
#include <iomanip>
#include <sstream>

int main()
{
    std::cout << std::setprecision(17);
    SHCMotionPose pose;
    for (std::string line; std::getline(std::cin, line);) {
        std::vector<std::string> f;
        std::istringstream input(line);
        for (std::string part; std::getline(input, part, '\t');) f.push_back(part);
        if (f[0] == "S" || f[0] == "F") {
            std::string source;
            for (size_t i = 0; i < f[1].size(); i += 2) source += char(std::stoi(f[1].substr(i, 2), nullptr, 16));
            auto d = SHCParseStyle(source);
            if (f[0] == "F") { std::cout << "FITS\t" << (SHCStyleFits(d, f[2]) ? "true" : "false") << '\n'; continue; }
            if (!d.valid) { std::cout << "INVALID\n"; continue; }
            // Android parameter bounds are float; match that native boundary here.
            std::cout << "STYLE\t" << (SHCStyleOptionsFit(d, std::stof(f[2]), std::stof(f[3])) ? "true" : "false");
            for (auto option : d.options) {
                std::cout << '\t';
                const char* hex = "0123456789abcdef";
                for (unsigned char ch : option.label) std::cout << hex[ch >> 4] << hex[ch & 15];
                std::cout << '=' << option.value;
            }
            std::cout << '\n';
        } else if (f[0] == "N") {
            double result = 0;
            int direction = std::stoi(f[5]);
            bool ok = SHCNumericValue(std::strtod(f[4].c_str(), nullptr), std::stod(f[1]), std::stod(f[2]),
                                      std::stod(f[3]), direction, direction == 0, result);
            if (ok) std::cout << "NUMBER\t" << result << '\n';
            else std::cout << "INVALID\n";
        } else if (f[0] == "P") {
            if (f[1] == "1") pose.reset();
            if (!pose.update(std::stod(f[2]), std::stod(f[3]), std::stod(f[4]), std::stod(f[5]))) {
                std::cout << "INVALID\n";
                continue;
            }
            std::cout << "POSE";
            for (double value : pose.rotation) std::cout << '\t' << value;
            std::cout << '\t' << pose.yaw << '\t' << pose.pitch << '\t' << pose.roll << '\n';
        } else if (f[0] == "G") {
            auto rect = SHCControlPercentRect(std::stod(f[1]), std::stod(f[2]), std::stod(f[3]), std::stod(f[4]));
            if (CGRectIsEmpty(rect)) { std::cout << "INVALID\n"; continue; }
            auto frame = SHCControlFrame(rect, CGSizeMake(317, 491));
            std::cout << "GEOMETRY\t" << std::floor(CGRectGetMinX(frame) + 1e-9)
                      << '\t' << std::floor(CGRectGetMinY(frame) + 1e-9)
                      << '\t' << std::floor(CGRectGetMaxX(frame) + 1e-9)
                      << '\t' << std::floor(CGRectGetMaxY(frame) + 1e-9) << '\n';
        } else {
            std::cout << "NUMBER\t" << SHCKnobDrag(std::stod(f[1]), std::stod(f[2]), std::stod(f[3]), f[4] == "true") << '\n';
        }
    }
}
