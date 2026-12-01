#include <iostream>
#include <vector>
#include <string>
// C++ 特性测试：容器、范围 for、字符串
int main() {
    std::vector<std::string> langs = {"C", "C++", "VSCode"};
    for (const auto& s : langs) {
        std::cout << "环境就绪: " << s << std::endl;
    }
    return 0;
}
